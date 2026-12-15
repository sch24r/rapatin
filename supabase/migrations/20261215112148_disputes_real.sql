-- Sengketa yang ditegakkan: tenggat respons mitra 24 jam (respond_by), cron
-- menandai lewat batas, admin baru bisa memutuskan setelah mitra menanggapi
-- atau tenggat lewat, admin diberi tahu tiap ada laporan/tanggapan/terlambat,
-- dan refund sengketa meminta rekening penyewa (refund_account_needed).
alter table public.disputes
  add column respond_by timestamptz,
  add column respond_overdue boolean not null default false;
update public.disputes set respond_by = opened_at + interval '24 hours' where respond_by is null;
alter table public.disputes alter column respond_by set not null;

create function public.set_dispute_respond_by()
returns trigger
language plpgsql set search_path = ''
as $$
begin
  new.respond_by := coalesce(new.respond_by, new.opened_at + interval '24 hours');
  return new;
end $$;
create trigger disputes_respond_by before insert on public.disputes
for each row execute function public.set_dispute_respond_by();

create function public.notify_admins(
  p_type public.notification_type, p_title text, p_body text, p_booking uuid
) returns void
language plpgsql security definer set search_path = ''
as $$
declare v_a uuid;
begin
  for v_a in select id from public.profiles where role = 'admin' loop
    perform public.notify_user(v_a, p_type, p_title, p_body, p_booking);
  end loop;
end $$;
revoke execute on function public.notify_admins(public.notification_type, text, text, uuid) from public, anon, authenticated;

create or replace function public.open_dispute(p_booking_id uuid, p_description text, p_evidence text[])
returns public.disputes
language plpgsql security definer set search_path = ''
as $$
declare
  v_uid uuid := (select auth.uid()); v_role public.user_role := (select public.app_role());
  v_b public.bookings; v_set public.platform_settings; v_d public.disputes;
begin
  if v_role not in ('renter', 'partner') then raise exception 'forbidden'; end if;
  select * into v_b from public.bookings where id = p_booking_id for update;
  if not found then raise exception 'booking_not_found'; end if;
  if v_role = 'renter' and v_b.renter_id <> v_uid then raise exception 'forbidden'; end if;
  if v_role = 'partner' and not public.is_partner_of_venue(v_b.venue_id) then raise exception 'forbidden'; end if;
  if v_b.paid_at is null or v_b.status = 'cancelled' then raise exception 'invalid_status'; end if;
  select * into v_set from public.platform_settings;
  if now() < v_b.starts_at or now() > v_b.ends_at + make_interval(hours => v_set.dispute_window_after_end_hours) then
    raise exception 'dispute_window';
  end if;
  if length(btrim(coalesce(p_description, ''))) < 10 then raise exception 'description_required'; end if;
  if coalesce(array_length(p_evidence, 1), 0) not between 1 and 5 then raise exception 'evidence_required'; end if;
  if exists (select 1 from public.disputes where booking_id = v_b.id and reporter_id = v_uid) then
    raise exception 'dispute_exists';
  end if;
  insert into public.disputes (booking_id, reporter_id, reporter_role, description, evidence_paths, respond_by)
    values (v_b.id, v_uid, v_role, btrim(p_description), p_evidence, now() + interval '24 hours')
    returning * into v_d;
  if v_role = 'renter' then
    update public.payouts set held_by_dispute = true, status = 'held'
      where booking_id = v_b.id and status in ('held', 'ready');
    perform public.notify_user((select partner_id from public.venues where id = v_b.venue_id), 'dispute_opened',
      'Laporan masalah ' || v_b.code, 'Tanggapi dalam 24 jam. Dana ditahan sampai admin memutuskan.', v_b.id);
  end if;
  perform public.notify_admins('dispute_opened', 'Sengketa baru ' || v_b.code,
    case when v_role = 'renter' then 'Penyewa' else 'Mitra' end || ' melapor. Mitra punya 24 jam untuk menanggapi.', v_b.id);
  return v_d;
end $$;

create or replace function public.respond_dispute(p_dispute_id uuid, p_response text, p_evidence text[])
returns public.disputes
language plpgsql security definer set search_path = ''
as $$
declare v_d public.disputes; v_b public.bookings;
begin
  select * into v_d from public.disputes where id = p_dispute_id for update;
  if not found then raise exception 'not_found'; end if;
  select * into v_b from public.bookings where id = v_d.booking_id;
  if not public.is_partner_of_venue(v_b.venue_id) then raise exception 'forbidden'; end if;
  if v_d.status <> 'open' then raise exception 'already_processed'; end if;
  if v_d.reporter_role <> 'renter' then raise exception 'invalid_status'; end if;
  -- Satu tanggapan saja, dan hanya sebelum tenggat.
  if v_d.partner_responded_at is not null then raise exception 'already_responded'; end if;
  if now() > v_d.respond_by then raise exception 'respond_overdue'; end if;
  if length(btrim(coalesce(p_response, ''))) < 5 then raise exception 'description_required'; end if;
  update public.disputes set partner_response = btrim(p_response),
    partner_evidence_paths = coalesce(p_evidence, '{}'), partner_responded_at = now()
  where id = v_d.id returning * into v_d;
  perform public.notify_admins('dispute_responded', 'Mitra menanggapi ' || v_b.code,
    'Sengketa siap diputuskan.', v_b.id);
  return v_d;
end $$;

create or replace function public.resolve_dispute(
  p_dispute_id uuid, p_outcome public.dispute_outcome,
  p_partial_refund integer default null, p_note text default null
) returns public.disputes
language plpgsql security definer set search_path = ''
as $$
declare
  v_d public.disputes; v_b public.bookings; v_p public.payouts; v_net integer;
  v_refund integer := 0; v_renter_report boolean; v_partner uuid; v_who uuid;
begin
  if not public.is_admin() then raise exception 'forbidden'; end if;
  select * into v_d from public.disputes where id = p_dispute_id for update;
  if not found then raise exception 'not_found'; end if;
  if v_d.status <> 'open' then raise exception 'already_processed'; end if;
  select * into v_b from public.bookings where id = v_d.booking_id;
  select partner_id into v_partner from public.venues where id = v_b.venue_id;
  v_renter_report := v_d.reporter_role = 'renter';
  -- Beri mitra kesempatan menjawab: putusan hanya setelah ditanggapi atau tenggat lewat.
  if v_renter_report and v_d.partner_responded_at is null and now() <= v_d.respond_by then
    raise exception 'await_response';
  end if;
  if v_renter_report and p_outcome not in ('release', 'full_refund', 'partial_refund') then raise exception 'invalid_outcome'; end if;
  if not v_renter_report and p_outcome not in ('noted', 'warning') then raise exception 'invalid_outcome'; end if;
  select * into v_p from public.payouts where booking_id = v_b.id for update;
  v_net := coalesce(v_p.net, v_b.room_fee + v_b.min_order_total - v_b.discount
             - least((select partner_fee from public.platform_settings),
                     greatest(v_b.room_fee + v_b.min_order_total - v_b.discount, 0)));
  if p_outcome = 'partial_refund' and (coalesce(p_partial_refund, 0) <= 0 or p_partial_refund > v_net) then
    raise exception 'invalid_amount';
  end if;

  if v_renter_report and v_p.id is not null then
    if p_outcome = 'full_refund' then
      update public.payouts set status = 'cancelled', held_by_dispute = false where id = v_p.id;
      v_refund := v_b.paid_amount;
    elsif p_outcome = 'partial_refund' then
      update public.payouts set net = v_net - p_partial_refund, held_by_dispute = false,
        ready_at = greatest(ready_at, now()) where id = v_p.id;
      v_refund := p_partial_refund;
    else
      update public.payouts set held_by_dispute = false, ready_at = greatest(ready_at, now()) where id = v_p.id;
    end if;
  end if;

  if v_refund > 0 then
    insert into public.cancellations (booking_id, cancelled_by, reason, refund_amount)
      values (v_b.id, 'admin', 'Keputusan sengketa', v_refund)
      on conflict (booking_id) do update set refund_amount = excluded.refund_amount;
    insert into public.partner_penalties (partner_id, booking_id, reason)
      values (v_partner, v_b.id, 'dispute_upheld');
    perform public.notify_user(v_partner, 'partner_penalty', 'Penalti tercatat',
      'Laporan penyewa dinyatakan benar oleh admin.', v_b.id);
    perform public.notify_user(v_b.renter_id, 'refund_account_needed', 'Isi rekening refund ' || v_b.code,
      'Refund Rp' || v_refund || ' disetujui. Isi rekening tujuan di detail booking agar admin bisa mentransfer.', v_b.id);
  end if;

  update public.disputes set status = 'resolved', outcome = p_outcome, partial_refund_amount = p_partial_refund,
    admin_note = p_note, admin_id = (select auth.uid()), resolved_at = now()
  where id = v_d.id returning * into v_d;
  perform public.log_admin('resolve_dispute', 'disputes', v_d.id::text, p_outcome::text);
  for v_who in select distinct x from unnest(array[v_d.reporter_id, case when v_renter_report then v_partner end]) x where x is not null loop
    perform public.notify_user(v_who, 'dispute_resolved', 'Laporan ' || v_b.code || ' diputuskan',
      'Keputusan admin: ' || p_outcome::text || '. Keputusan bersifat final.', v_b.id);
  end loop;
  return v_d;
end $$;

-- Cron: tandai laporan penyewa yang mitranya lewat tenggat.
create or replace function public.mark_overdue_disputes()
returns void
language plpgsql security definer set search_path = ''
as $$
declare v_d public.disputes; v_code text;
begin
  for v_d in select * from public.disputes
             where status = 'open' and reporter_role = 'renter' and partner_responded_at is null
               and not respond_overdue and now() > respond_by for update skip locked loop
    update public.disputes set respond_overdue = true where id = v_d.id;
    select code into v_code from public.bookings where id = v_d.booking_id;
    perform public.notify_admins('dispute_overdue', 'Mitra tidak menanggapi ' || v_code,
      'Tenggat 24 jam lewat. Sengketa bisa diputuskan sekarang.', v_d.booking_id);
  end loop;
end $$;
revoke execute on function public.mark_overdue_disputes() from public, anon, authenticated;

create or replace function public.run_scheduled_jobs()
returns void
language plpgsql security definer set search_path = ''
as $$
declare
  v_set public.platform_settings;
  v_b public.bookings;
  v_venue public.venues;
  v_r public.reschedule_requests;
  v_p public.payouts;
  v_refund integer;
begin
  select * into v_set from public.platform_settings;

  for v_b in
    select * from public.bookings
    where status in ('pending_confirmation', 'awaiting_payment', 'partially_paid', 'paid')
    order by created_at
    for update skip locked
  loop
    select * into v_venue from public.venues where id = v_b.venue_id;

    if v_b.status = 'pending_confirmation' then
      if now() > v_b.response_deadline then
        update public.bookings set status = 'expired' where id = v_b.id;
        perform public.notify_user(v_b.renter_id, 'booking_expired_no_response', 'Booking ' || v_b.code || ' kedaluwarsa',
          'Mitra tidak merespons tepat waktu. Coba tempat lain.', v_b.id);
        perform public.notify_user(v_venue.partner_id, 'booking_expired_no_response', 'Booking ' || v_b.code || ' kedaluwarsa',
          'Batas respons terlewat.', v_b.id);
      elsif now() >= public.business_deadline(v_venue.open_minute, v_venue.close_minute, v_venue.closed_weekdays,
                       v_b.created_at, v_set.partner_response_reminder_minutes) then
        perform public.notify_user(v_venue.partner_id, 'response_reminder', 'Segera balas ' || v_b.code,
          'Batas respons hampir habis.', v_b.id);
      end if;

    elsif v_b.status = 'awaiting_payment' then
      if v_b.payment_deadline is not null and now() > v_b.payment_deadline then
        update public.bookings set status = 'expired' where id = v_b.id;
        perform public.notify_user(v_b.renter_id, 'payment_expired', 'Booking ' || v_b.code || ' kedaluwarsa',
          'Batas pembayaran lewat. Slot dibuka kembali.', v_b.id);
        perform public.notify_user(v_venue.partner_id, 'payment_expired', 'Booking ' || v_b.code || ' kedaluwarsa',
          'Penyewa tidak membayar tepat waktu.', v_b.id);
      elsif v_b.payment_deadline is not null
        and now() >= v_b.payment_deadline - make_interval(mins => v_set.payment_reminder_before_minutes) then
        -- Satu pengingat per jendela pembayaran.
        if not exists (select 1 from public.notifications
                       where booking_id = v_b.id and type = 'payment_reminder'
                         and created_at > now() - make_interval(mins => v_set.payment_window_minutes)) then
          perform public.notify_user(v_b.renter_id, 'payment_reminder', 'Segera bayar ' || v_b.code,
            'Sisa ' || v_set.payment_reminder_before_minutes || ' menit.', v_b.id);
        end if;
      end if;

    elsif v_b.status = 'partially_paid' then
      if v_b.payment_deadline is not null and now() > v_b.payment_deadline then
        -- Pelunasan lewat batas: batal otomatis, uang yang sudah masuk dikembalikan.
        v_refund := greatest(v_b.paid_amount - v_set.service_fee, 0);
        update public.bookings set status = 'cancelled', cancelled_by = 'admin',
          cancel_reason = 'Pelunasan melewati batas waktu', cancelled_at = now(), topup_amount = null
        where id = v_b.id;
        insert into public.cancellations (booking_id, cancelled_by, reason, refund_amount, status, completed_at)
        values (v_b.id, 'admin', 'Pelunasan melewati batas waktu', v_refund,
                case when v_refund > 0 then 'processing' else 'done' end::public.refund_status,
                case when v_refund > 0 then null else now() end);
        perform public.notify_user(v_b.renter_id, 'payment_expired', 'Booking ' || v_b.code || ' dibatalkan',
          case when v_refund > 0 then 'Pelunasan melewati batas. Rp' || v_refund || ' dikembalikan; isi rekening refund di detail booking.'
               else 'Pelunasan melewati batas waktu.' end, v_b.id);
        perform public.notify_user(v_venue.partner_id, 'payment_expired', 'Booking ' || v_b.code || ' dibatalkan',
          'Penyewa tidak melunasi tepat waktu. Slot dibuka kembali.', v_b.id);
      end if;

    elsif v_b.status = 'paid' then
      if v_b.checked_in_at is null and now() >= v_b.starts_at + make_interval(mins => v_set.no_show_tolerance_minutes) then
        update public.bookings set status = 'no_show' where id = v_b.id;
        perform public.notify_user(v_b.renter_id, 'no_show', 'Tidak datang ' || v_b.code,
          'Toleransi ' || v_set.no_show_tolerance_minutes || ' menit terlewat. Dana tidak dikembalikan.', v_b.id);
        perform public.notify_user(v_venue.partner_id, 'no_show', 'Tamu tidak datang ' || v_b.code,
          'Dana tetap menjadi hakmu.', v_b.id);
      elsif v_b.checked_in_at is not null and now() >= v_b.ends_at then
        update public.bookings set status = 'completed', completed_at = now() where id = v_b.id;
        perform public.notify_user(v_b.renter_id, 'rating_request', 'Bagaimana acaranya?',
          'Beri rating untuk ' || v_venue.name || '.', v_b.id);
      else
        if now() >= v_b.starts_at - make_interval(hours => v_set.renter_reminder_hours) then
          perform public.notify_user(v_b.renter_id, 'event_reminder_renter', 'Besok acara ' || v_b.event_name,
            'Tunjukkan kode ' || v_b.code || ' ke kasir.', v_b.id);
        end if;
        if now() >= v_b.starts_at - make_interval(hours => v_set.partner_reminder_hours) then
          perform public.notify_user(v_venue.partner_id, 'event_reminder_partner', 'Acara 2 jam lagi',
            'Pasang tanda Reserved untuk ' || v_b.code || '.', v_b.id);
        end if;
        if now() >= v_b.starts_at then
          perform public.notify_user(v_b.renter_id, 'event_started', 'Acara dimulai',
            'Ada masalah? Gunakan "Laporkan Masalah".', v_b.id);
        end if;
      end if;
    end if;
  end loop;

  for v_r in select * from public.reschedule_requests
             where status = 'pending' and now() > response_deadline for update skip locked loop
    update public.reschedule_requests set status = 'lapsed' where id = v_r.id;
    select * into v_b from public.bookings where id = v_r.booking_id;
    perform public.notify_user(v_b.renter_id, 'reschedule_lapsed', 'Ubah jadwal ' || v_b.code || ' kedaluwarsa',
      'Mitra tidak merespons. Jadwal lama tetap berlaku.', v_b.id);
  end loop;

  for v_p in
    select p.* from public.payouts p
    join public.bookings b on b.id = p.booking_id
    where p.status = 'held' and not p.held_by_dispute and now() >= p.ready_at
      and (b.status in ('completed', 'no_show') or (b.status = 'cancelled' and b.paid_at is not null))
    for update of p skip locked
  loop
    update public.payouts set status = 'ready' where id = v_p.id;
    perform public.notify_user(v_p.partner_id, 'payout_ready', 'Dana siap dicairkan',
      'Admin mentransfer paling lambat 24 jam.', v_p.booking_id);
  end loop;

  perform public.mark_overdue_disputes();
end $$;

revoke execute on function public.run_scheduled_jobs() from public, anon, authenticated;
