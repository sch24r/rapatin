-- Pembayaran bertahap. Penyewa tak lagi mengisi nominal transfer: admin yang
-- menetapkan nominal masuk tiap bukti. Booking lunas bila total nominal valid
-- >= total_amount; kurang -> 'partially_paid' dan admin bisa menerbitkan QRIS
-- untuk sisa. Satu booking bisa punya beberapa pembayaran.
-- Minimum harga ruang/booking turun menjadi Rp10.000 (platform_settings.min_room_rate);
-- fee mitra pada payout dibatasi sebesar gross (net tak pernah negatif).

alter table public.platform_settings
  add column min_room_rate integer not null default 10000 check (min_room_rate > 0),
  add column settle_window_hours integer not null default 24 check (settle_window_hours > 0);

alter table public.bookings
  add column paid_amount integer not null default 0 check (paid_amount >= 0),
  add column topup_amount integer check (topup_amount > 0);

alter table public.payments
  alter column transferred_amount drop not null,
  add column confirmed_amount integer check (confirmed_amount > 0);

-- Data lama: yang sudah lunas dihitung penuh.
update public.payments set confirmed_amount = transferred_amount where status = 'valid';
update public.bookings set paid_amount = total_amount where paid_at is not null;

alter table public.bookings drop constraint bookings_no_overlap;
alter table public.bookings add constraint bookings_no_overlap exclude using gist (
  room_id with =,
  public.booking_range(starts_at, ends_at) with &&
) where (status in ('awaiting_payment', 'awaiting_verification', 'partially_paid', 'paid'));

create or replace function public.slot_taken(
  p_room_id uuid,
  p_starts timestamptz,
  p_ends timestamptz,
  p_except_booking uuid default null
) returns boolean
language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1 from public.bookings b
    where b.room_id = p_room_id
      and b.id is distinct from p_except_booking
      and b.status in ('awaiting_payment', 'awaiting_verification', 'partially_paid', 'paid')
      and public.booking_range(b.starts_at, b.ends_at) && public.booking_range(p_starts, p_ends)
  ) or exists (
    select 1 from public.slot_blocks sb
    where sb.room_id = p_room_id
      and (
        (not sb.weekly_repeat and sb.starts_at < p_ends and p_starts < sb.ends_at)
        or (
          sb.weekly_repeat
          and extract(isodow from p_starts at time zone 'Asia/Jakarta')
              = extract(isodow from sb.starts_at at time zone 'Asia/Jakarta')
          and public.local_minute(p_starts) < public.local_minute(sb.ends_at)
          and public.local_minute(sb.starts_at) < public.local_minute(p_ends)
        )
      )
  )
$$;

create or replace function public.check_slot_block()
returns trigger
language plpgsql set search_path = ''
as $$
begin
  if exists (
    select 1 from public.bookings b
    where b.room_id = new.room_id and b.status in ('awaiting_payment', 'awaiting_verification', 'partially_paid', 'paid')
      and b.starts_at < new.ends_at and new.starts_at < b.ends_at
  ) then
    raise exception 'slot_has_booking';
  end if;
  return new;
end $$;

create or replace function public.room_busy_slots(p_room_id uuid, p_from timestamptz, p_to timestamptz)
returns table (starts_at timestamptz, ends_at timestamptz)
language sql stable security definer set search_path = ''
as $$
  select b.starts_at, b.ends_at from public.bookings b
  where b.room_id = p_room_id and b.status in ('awaiting_payment', 'awaiting_verification', 'partially_paid', 'paid')
    and b.starts_at < p_to and p_from < b.ends_at
  union all
  select sb.starts_at, sb.ends_at from public.slot_blocks sb
  where sb.room_id = p_room_id and not sb.weekly_repeat and sb.starts_at < p_to and p_from < sb.ends_at
  union all
  -- Blok mingguan: satu baris per hari yang cocok di rentang (jam dinding WIB).
  select w.starts_at, w.ends_at from (
    select
      ((g.day + (sb.starts_at at time zone 'Asia/Jakarta')::time) at time zone 'Asia/Jakarta') as starts_at,
      ((g.day + (sb.ends_at at time zone 'Asia/Jakarta')::time) at time zone 'Asia/Jakarta') as ends_at
    from public.slot_blocks sb
    cross join lateral (
      select ((p_from at time zone 'Asia/Jakarta')::date + n)::timestamp as day
      from generate_series(0, (p_to at time zone 'Asia/Jakarta')::date - (p_from at time zone 'Asia/Jakarta')::date) n
    ) g
    where sb.room_id = p_room_id and sb.weekly_repeat
      and extract(isodow from g.day) = extract(isodow from sb.starts_at at time zone 'Asia/Jakarta')
  ) w
  where w.starts_at < p_to and p_from < w.ends_at
$$;

-- Minimum harga: dari platform_settings, bukan fee mitra.
create or replace function public.guard_room_rate()
returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  if (select auth.uid()) is not null
     and (tg_op = 'INSERT' or new.hourly_rate is distinct from old.hourly_rate)
     and new.hourly_rate < (select min_room_rate from public.platform_settings) then
    raise exception 'min_rate';
  end if;
  return new;
end $$;

create or replace function public.guard_booking_gross()
returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  if (select auth.uid()) is not null
     and new.room_fee + new.min_order_total - new.discount
         < (select min_room_rate from public.platform_settings) then
    raise exception 'below_minimum';
  end if;
  return new;
end $$;

-- Lunas penuh: kunci status, buat payout (fee mitra tak melebihi gross).
create function public._finalize_payment(p_booking_id uuid)
returns public.bookings
language plpgsql security definer set search_path = ''
as $$
declare
  v_b public.bookings; v_set public.platform_settings; v_venue public.venues;
  v_partner public.profiles; v_gross integer; v_fee integer;
begin
  select * into v_b from public.bookings where id = p_booking_id for update;
  select * into v_set from public.platform_settings;
  select * into v_venue from public.venues where id = v_b.venue_id;
  update public.bookings set
    status = 'paid', paid_at = now(), payment_paused_remaining_seconds = null, topup_amount = null,
    cancel_deadline = starts_at - make_interval(hours => v_set.cancel_deadline_hours)
  where id = v_b.id returning * into v_b;

  v_gross := v_b.room_fee + v_b.min_order_total - v_b.discount;
  v_fee := least(v_set.partner_fee, greatest(v_gross, 0));
  select * into v_partner from public.profiles where id = v_venue.partner_id;
  insert into public.payouts (
    booking_id, partner_id, gross, partner_fee, net, ready_at,
    recipient_bank, recipient_account_number, recipient_account_name
  ) values (
    v_b.id, v_partner.id, v_gross, v_fee, v_gross - v_fee,
    v_b.ends_at + make_interval(hours => v_set.payout_ready_after_end_hours),
    coalesce(v_partner.bank_name, ''), coalesce(v_partner.bank_account_number, ''),
    coalesce(v_partner.bank_account_name, '')
  );
  perform public.notify_user(v_b.renter_id, 'booking_paid', 'Booking ' || v_b.code || ' lunas',
    'Tunjukkan kode booking ke kasir. Kontak kafe kini terbuka.', v_b.id);
  perform public.notify_user(v_venue.partner_id, 'booking_paid', 'Booking ' || v_b.code || ' lunas',
    v_b.event_name || ' · siapkan ruangan.', v_b.id);
  return v_b;
end $$;
revoke execute on function public._finalize_payment(uuid) from public, anon, authenticated;

drop function public.submit_payment_proof(uuid, text, text, integer, text, text);
create function public.submit_payment_proof(
  p_booking_id uuid,
  p_proof_path text,
  p_proof_hash text,
  p_sender_bank text,
  p_sender_account_name text
) returns public.payments
language plpgsql security definer set search_path = ''
as $$
declare
  v_b public.bookings;
  v_p public.payments;
begin
  select * into v_b from public.bookings where id = p_booking_id for update;
  if not found or v_b.renter_id <> (select auth.uid()) then raise exception 'forbidden'; end if;
  -- Pembayaran pertama, atau pelunasan setelah admin menerbitkan QRIS sisa.
  if not (v_b.status = 'awaiting_payment' or (v_b.status = 'partially_paid' and v_b.topup_amount is not null)) then
    raise exception 'invalid_status';
  end if;
  if v_b.payment_deadline is not null and now() > v_b.payment_deadline then raise exception 'payment_expired'; end if;
  if length(btrim(coalesce(p_sender_account_name, ''))) < 3 then raise exception 'sender_name_required'; end if;
  if btrim(coalesce(p_sender_bank, '')) = '' then raise exception 'sender_bank_required'; end if;
  if coalesce(p_proof_path, '') = '' or coalesce(p_proof_hash, '') = '' then raise exception 'proof_required'; end if;
  if exists (select 1 from public.payments where proof_hash = p_proof_hash and status <> 'rejected') then
    raise exception 'duplicate_proof';
  end if;

  insert into public.payments (booking_id, proof_path, proof_hash, sender_bank, sender_account_name)
  values (p_booking_id, p_proof_path, p_proof_hash, p_sender_bank, btrim(p_sender_account_name))
  returning * into v_p;

  -- Waktu bayar dibekukan selama menunggu verifikasi admin.
  update public.bookings set
    status = 'awaiting_verification',
    payment_paused_remaining_seconds = case when v_b.payment_deadline is null then null
      else greatest(0, extract(epoch from (v_b.payment_deadline - now()))::integer) end
  where id = p_booking_id;

  perform public.notify_user(v_b.renter_id, 'proof_received', 'Bukti bayar ' || v_b.code || ' diterima',
    'Admin memeriksa dalam ' || 30 || ' menit pada jam kerja.', v_b.id);
  return v_p;
end $$;

drop function public.verify_payment(uuid, boolean, text);
create function public.verify_payment(
  p_payment_id uuid,
  p_accept boolean,
  p_reject_reason text default null,
  p_amount integer default null
) returns public.bookings
language plpgsql security definer set search_path = ''
as $$
declare
  v_p public.payments;
  v_b public.bookings;
  v_set public.platform_settings;
  v_venue public.venues;
  v_rejected integer;
  v_remaining integer;
  v_paid integer;
begin
  if not public.is_admin() then raise exception 'forbidden'; end if;
  select * into v_p from public.payments where id = p_payment_id for update;
  if not found then raise exception 'payment_not_found'; end if;
  select * into v_b from public.bookings where id = v_p.booking_id for update;
  if v_p.status <> 'pending' or v_b.status <> 'awaiting_verification' then raise exception 'already_processed'; end if;
  select * into v_set from public.platform_settings;
  select * into v_venue from public.venues where id = v_b.venue_id;

  if not p_accept then
    if btrim(coalesce(p_reject_reason, '')) = '' then raise exception 'reason_required'; end if;
    update public.payments set status = 'rejected', reject_reason = p_reject_reason,
      admin_id = (select auth.uid()), verified_at = now() where id = v_p.id;
    perform public.log_admin('reject_payment', 'payments', v_p.id::text, p_reject_reason);
    if v_b.paid_amount > 0 then
      -- Bukti pelunasan ditolak: uang yang sudah masuk tetap aman; QRIS sisa tetap berlaku.
      update public.bookings set
        status = 'partially_paid', payment_paused_remaining_seconds = null,
        payment_deadline = now() + make_interval(hours => v_set.settle_window_hours)
      where id = v_b.id returning * into v_b;
      perform public.notify_user(v_b.renter_id, 'proof_rejected', 'Bukti bayar ' || v_b.code || ' ditolak',
        p_reject_reason || '. Unggah bukti yang benar sebelum batas pelunasan.', v_b.id);
      return v_b;
    end if;
    select count(*) into v_rejected from public.payments where booking_id = v_b.id and status = 'rejected';
    if v_rejected > v_set.max_reuploads then
      update public.bookings set status = 'expired', reupload_count = v_rejected
        where id = v_b.id returning * into v_b;
      perform public.notify_user(v_b.renter_id, 'payment_expired', 'Booking ' || v_b.code || ' dibatalkan',
        'Bukti ditolak ' || v_rejected || 'x. Buat booking baru jika masih ingin memesan.', v_b.id);
      perform public.notify_user(v_venue.partner_id, 'payment_expired', 'Booking ' || v_b.code || ' kedaluwarsa',
        'Penyewa tidak berhasil membayar. Slot dibuka kembali.', v_b.id);
    else
      update public.bookings set
        status = 'awaiting_payment', reupload_count = v_rejected,
        reupload_deadline = now() + make_interval(mins => v_set.reupload_window_minutes),
        payment_deadline = now() + make_interval(mins => v_set.reupload_window_minutes),
        payment_paused_remaining_seconds = null
      where id = v_b.id returning * into v_b;
      perform public.notify_user(v_b.renter_id, 'proof_rejected', 'Bukti bayar ' || v_b.code || ' ditolak',
        p_reject_reason || '. Unggah ulang dalam ' || v_set.reupload_window_minutes || ' menit.', v_b.id);
    end if;
    return v_b;
  end if;

  v_remaining := v_b.total_amount - v_b.paid_amount;
  if p_amount is null or p_amount <= 0 then raise exception 'amount_required'; end if;
  if p_amount > v_remaining then raise exception 'invalid_amount'; end if;
  v_paid := v_b.paid_amount + p_amount;

  update public.payments set status = 'valid', confirmed_amount = p_amount,
    admin_id = (select auth.uid()), verified_at = now() where id = v_p.id;
  update public.bookings set paid_amount = v_paid, topup_amount = null where id = v_b.id;
  perform public.log_admin('accept_payment', 'payments', v_p.id::text, p_amount::text);

  if v_paid >= v_b.total_amount then
    return public._finalize_payment(v_b.id);
  end if;
  update public.bookings set
    status = 'partially_paid', payment_paused_remaining_seconds = null,
    payment_deadline = now() + make_interval(hours => v_set.settle_window_hours)
  where id = v_b.id returning * into v_b;
  perform public.notify_user(v_b.renter_id, 'payment_partial', 'Pembayaran ' || v_b.code || ' baru sebagian',
    'Masuk Rp' || p_amount || ', sisa Rp' || (v_b.total_amount - v_paid) || '. Admin akan menerbitkan QRIS untuk sisanya.', v_b.id);
  return v_b;
end $$;

-- Admin menerbitkan QRIS dinamis untuk sisa tagihan.
create function public.issue_topup_qris(p_booking_id uuid)
returns public.bookings
language plpgsql security definer set search_path = ''
as $$
declare v_b public.bookings; v_set public.platform_settings;
begin
  if not public.is_admin() then raise exception 'forbidden'; end if;
  select * into v_b from public.bookings where id = p_booking_id for update;
  if not found then raise exception 'booking_not_found'; end if;
  if v_b.status <> 'partially_paid' then raise exception 'invalid_status'; end if;
  select * into v_set from public.platform_settings;
  update public.bookings set
    topup_amount = total_amount - paid_amount,
    payment_deadline = now() + make_interval(hours => v_set.settle_window_hours)
  where id = v_b.id returning * into v_b;
  perform public.log_admin('issue_topup_qris', 'bookings', v_b.id::text, v_b.topup_amount::text);
  perform public.notify_user(v_b.renter_id, 'topup_issued', 'Tagihan sisa ' || v_b.code,
    'Bayar sisa Rp' || v_b.topup_amount || ' lewat QRIS di detail booking sebelum batas waktu.', v_b.id);
  return v_b;
end $$;

-- Admin salah mengisi nominal: koreksi selama booking belum lunas penuh.
create function public.correct_payment_amount(p_payment_id uuid, p_amount integer, p_note text default null)
returns public.bookings
language plpgsql security definer set search_path = ''
as $$
declare v_p public.payments; v_b public.bookings; v_others integer;
begin
  if not public.is_admin() then raise exception 'forbidden'; end if;
  select * into v_p from public.payments where id = p_payment_id for update;
  if not found then raise exception 'payment_not_found'; end if;
  select * into v_b from public.bookings where id = v_p.booking_id for update;
  if v_p.status <> 'valid' or v_b.status <> 'partially_paid' then raise exception 'invalid_status'; end if;
  v_others := v_b.paid_amount - v_p.confirmed_amount;
  if p_amount is null or p_amount <= 0 or v_others + p_amount > v_b.total_amount then raise exception 'invalid_amount'; end if;
  update public.payments set confirmed_amount = p_amount where id = v_p.id;
  update public.bookings set paid_amount = v_others + p_amount, topup_amount = null where id = v_b.id returning * into v_b;
  perform public.log_admin('correct_payment_amount', 'payments', v_p.id::text, coalesce(p_note, '') || ' ' || p_amount::text);
  if v_b.paid_amount >= v_b.total_amount then
    return public._finalize_payment(v_b.id);
  end if;
  perform public.notify_user(v_b.renter_id, 'payment_partial', 'Nominal ' || v_b.code || ' dikoreksi',
    'Total masuk Rp' || v_b.paid_amount || ', sisa Rp' || (v_b.total_amount - v_b.paid_amount) || '.', v_b.id);
  return v_b;
end $$;

create or replace function public.cancel_booking(
  p_booking_id uuid,
  p_reason text default null,
  p_refund_bank text default null,
  p_refund_account_number text default null,
  p_refund_account_name text default null,
  p_force_majeure boolean default false
) returns public.bookings
language plpgsql security definer set search_path = ''
as $$
declare
  v_uid uuid := (select auth.uid());
  v_role public.user_role := (select public.app_role());
  v_b public.bookings;
  v_set public.platform_settings;
  v_venue public.venues;
  v_by public.cancelled_by;
  v_was_paid boolean;
  v_refund integer := 0;
begin
  select * into v_b from public.bookings where id = p_booking_id for update;
  if not found then raise exception 'booking_not_found'; end if;
  if v_b.status in ('rejected', 'expired', 'cancelled', 'completed', 'no_show') then raise exception 'invalid_status'; end if;
  select * into v_venue from public.venues where id = v_b.venue_id;
  select * into v_set from public.platform_settings;

  v_by := case v_role when 'renter' then 'renter' when 'partner' then 'partner' else 'admin' end::public.cancelled_by;
  if v_by = 'renter' and v_b.renter_id <> v_uid then raise exception 'forbidden'; end if;
  if v_by = 'partner' and v_venue.partner_id <> v_uid then raise exception 'forbidden'; end if;
  if p_force_majeure and v_by <> 'admin' then raise exception 'forbidden'; end if;
  if v_by <> 'renter' and btrim(coalesce(p_reason, '')) = '' then raise exception 'reason_required'; end if;

  -- Ada uang masuk (lunas atau sebagian). Pembayaran sebagian selalu bisa
  -- dibatalkan penyewa: booking belum terkonfirmasi, jadi tak ada batas H-1.
  v_was_paid := v_b.paid_amount > 0;
  if v_was_paid then
    if v_by = 'renter' then
      if v_b.status <> 'paid'
         or now() <= v_b.starts_at - make_interval(hours => v_set.cancel_deadline_hours) then
        v_refund := greatest(v_b.paid_amount - v_set.service_fee, 0);
        if v_refund > 0 and (coalesce(p_refund_bank, '') = '' or length(coalesce(p_refund_account_number, '')) < 8
           or length(btrim(coalesce(p_refund_account_name, ''))) < 3) then
          raise exception 'refund_account_required';
        end if;
      end if;
    else
      v_refund := v_b.paid_amount; -- 100% uang yang sudah masuk
    end if;
  end if;

  -- Bukti yang belum diverifikasi tidak boleh tertinggal di antrian admin.
  update public.payments set status = 'rejected', reject_reason = 'Booking dibatalkan', verified_at = now()
    where booking_id = v_b.id and status = 'pending';
  update public.bookings set status = 'cancelled', cancelled_by = v_by, cancel_reason = p_reason, cancelled_at = now(), topup_amount = null
    where id = v_b.id returning * into v_b;

  if v_was_paid then
    if v_refund > 0 then
      update public.payouts set status = 'cancelled' where booking_id = v_b.id and status <> 'paid';
    end if;
    insert into public.cancellations (
      booking_id, cancelled_by, reason, refund_amount, status, force_majeure,
      refund_bank, refund_account_number, refund_account_name, completed_at
    ) values (
      v_b.id, v_by, p_reason, v_refund, case when v_refund > 0 then 'processing' else 'done' end::public.refund_status,
      p_force_majeure, p_refund_bank, p_refund_account_number, p_refund_account_name,
      case when v_refund > 0 then null else now() end
    );
    if v_by = 'partner' then
      insert into public.partner_penalties (partner_id, booking_id, reason)
        values (v_venue.partner_id, v_b.id, 'partner_cancel');
      perform public.notify_user(v_venue.partner_id, 'partner_penalty', 'Penalti tercatat',
        'Kamu membatalkan booking yang sudah lunas.', v_b.id);
    end if;
  end if;

  if v_by = 'renter' then
    perform public.notify_user(v_venue.partner_id, 'booking_cancelled_by_renter',
      'Booking ' || v_b.code || ' dibatalkan penyewa', 'Slot dibuka kembali.', v_b.id);
    if v_refund > 0 then
      perform public.notify_user(v_b.renter_id, 'refund_processing', 'Refund ' || v_b.code || ' diproses',
        'Admin mentransfer paling lambat 2 hari.', v_b.id);
    end if;
  else
    perform public.notify_user(v_b.renter_id,
      case when p_force_majeure then 'booking_cancelled_force_majeure' else 'booking_cancelled_by_partner' end::public.notification_type,
      'Booking ' || v_b.code || ' dibatalkan',
      case when v_was_paid then 'Kamu menerima refund 100%. Isi rekening tujuan refund di detail booking.'
           else 'Alasan: ' || p_reason end, v_b.id);
    if v_by = 'admin' then
      perform public.notify_user(v_venue.partner_id,
        case when p_force_majeure then 'booking_cancelled_force_majeure' else 'booking_cancelled_by_partner' end::public.notification_type,
        'Booking ' || v_b.code || ' dibatalkan admin', p_reason, v_b.id);
      perform public.log_admin(case when p_force_majeure then 'force_majeure' else 'cancel_booking' end,
        'bookings', v_b.id::text, p_reason);
    end if;
  end if;
  return v_b;
end $$;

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
end $$;

revoke execute on function public.run_scheduled_jobs() from public, anon, authenticated;
