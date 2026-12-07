-- =====================================================================
-- 0003 — RPC alur booking (penyewa & mitra). Padanan: InMemoryBackend
-- (lib/data/dummy/in_memory_backend.dart). Kode galat = RuleViolation.code.
-- =====================================================================

create function public.create_booking(
  p_organization_id uuid,
  p_room_id uuid,
  p_starts_at timestamptz,
  p_ends_at timestamptz,
  p_guest_count integer,
  p_event_name text,
  p_notes text default null,
  p_accepted_rules boolean default false
) returns public.bookings
language plpgsql security definer set search_path = ''
as $$
declare
  v_uid uuid := (select auth.uid());
  v_set public.platform_settings;
  v_room public.rooms;
  v_venue public.venues;
  v_minutes integer;
  v_fee integer;
  v_min_order integer;
  v_discount integer := 0;
  v_promo uuid;
  v_row public.bookings;
begin
  if (select public.app_role()) is distinct from 'renter' then raise exception 'forbidden'; end if;
  select * into v_set from public.platform_settings;
  if (select qris_emv from public.payment_settings) is null then raise exception 'qris_unavailable'; end if;
  if not p_accepted_rules then raise exception 'rules_not_accepted'; end if;
  if not exists (select 1 from public.organizations where id = p_organization_id and owner_id = v_uid) then
    raise exception 'forbidden';
  end if;

  select * into v_room from public.rooms where id = p_room_id;
  if not found or not v_room.is_active then raise exception 'room_unavailable'; end if;
  select * into v_venue from public.venues where id = v_room.venue_id;
  if v_venue.verification <> 'verified' then raise exception 'room_unavailable'; end if;

  v_minutes := (extract(epoch from (p_ends_at - p_starts_at)) / 60)::integer;
  if extract(minute from (p_starts_at at time zone 'Asia/Jakarta'))::integer % 30 <> 0
     or extract(minute from (p_ends_at at time zone 'Asia/Jakarta'))::integer % 30 <> 0
     or extract(second from p_starts_at) <> 0 or extract(second from p_ends_at) <> 0 then
    raise exception 'invalid_range';
  end if;
  if v_minutes < 60 or v_minutes > v_room.max_duration_hours * 60 then raise exception 'invalid_range'; end if;
  if p_starts_at < now() + make_interval(mins => v_set.min_lead_minutes) then raise exception 'invalid_range'; end if;

  -- Jam buka & hari libur (WIB), harus satu hari.
  if (p_starts_at at time zone 'Asia/Jakarta')::date <> (p_ends_at at time zone 'Asia/Jakarta')::date
     or extract(isodow from p_starts_at at time zone 'Asia/Jakarta')::integer = any (v_venue.closed_weekdays)
     or public.local_minute(p_starts_at) < v_venue.open_minute
     or public.local_minute(p_ends_at) > v_venue.close_minute then
    raise exception 'outside_hours';
  end if;
  if p_guest_count < v_room.capacity_min or p_guest_count > v_room.capacity_max then
    raise exception 'capacity';
  end if;
  if public.slot_taken(p_room_id, p_starts_at, p_ends_at) then raise exception 'slot_taken'; end if;

  v_fee := round(v_room.hourly_rate * v_minutes / 60.0);
  v_min_order := v_room.min_order_per_person * p_guest_count;

  select p.id, round(v_fee * p.percent / 100.0)::integer into v_promo, v_discount
  from public.promos p
  where p.venue_id = v_venue.id and p.is_active
    and (not exists (select 1 from public.promo_rooms pr where pr.promo_id = p.id)
         or exists (select 1 from public.promo_rooms pr where pr.promo_id = p.id and pr.room_id = p_room_id))
    and extract(isodow from p_starts_at at time zone 'Asia/Jakarta')::integer = any (p.weekdays)
    and (p.min_guests is null or p_guest_count >= p.min_guests)
    and public.local_minute(p_starts_at) >= p.start_minute
    and public.local_minute(p_ends_at) <= p.end_minute
  limit 1;
  v_discount := coalesce(v_discount, 0);

  insert into public.bookings (
    code, renter_id, organization_id, room_id, venue_id, promo_id, event_name, notes,
    starts_at, ends_at, guest_count, room_fee, min_order_total, discount, service_fee,
    unique_code, total_amount, response_deadline
  ) values (
    'RPT-' || lpad(nextval('public.booking_code_seq')::text, 4, '0'),
    v_uid, p_organization_id, p_room_id, v_venue.id, v_promo, p_event_name, p_notes,
    p_starts_at, p_ends_at, p_guest_count, v_fee, v_min_order, v_discount, v_set.service_fee,
    0, v_fee + v_min_order - v_discount + v_set.service_fee,
    public.business_deadline(v_venue.open_minute, v_venue.close_minute, v_venue.closed_weekdays, now(),
                             v_set.partner_response_business_minutes)
  ) returning * into v_row;

  perform public.notify_user(v_venue.partner_id, 'booking_requested',
    'Booking baru ' || v_row.code, p_event_name || ' · ' || p_guest_count || ' orang. Balas sebelum batas respons.', v_row.id);
  return v_row;
end $$;

create function public.respond_booking(
  p_booking_id uuid,
  p_accept boolean,
  p_reason public.reject_reason default null
) returns public.bookings
language plpgsql security definer set search_path = ''
as $$
declare
  v_uid uuid := (select auth.uid());
  v_b public.bookings;
  v_base integer;
  v_code integer;
  v_same_day boolean;
  v_deadline timestamptz;
  v_set public.platform_settings;
begin
  select * into v_b from public.bookings where id = p_booking_id for update;
  if not found then raise exception 'booking_not_found'; end if;
  if not public.is_partner_of_venue(v_b.venue_id) then raise exception 'forbidden'; end if;
  if v_b.status <> 'pending_confirmation' then raise exception 'invalid_status'; end if;
  if now() > v_b.response_deadline then raise exception 'response_expired'; end if;
  select * into v_set from public.platform_settings;

  if not p_accept then
    if p_reason is null then raise exception 'reason_required'; end if;
    update public.bookings set status = 'rejected', reject_reason = p_reason
      where id = v_b.id returning * into v_b;
    perform public.notify_user(v_b.renter_id, 'booking_rejected', 'Booking ' || v_b.code || ' ditolak',
      'Kamu bisa memilih jadwal atau tempat lain.', v_b.id);
    return v_b;
  end if;

  if public.slot_taken(v_b.room_id, v_b.starts_at, v_b.ends_at, v_b.id) then raise exception 'slot_taken'; end if;

  -- Kode unik 1–999 yang belum dipakai untuk nominal dasar yang sama.
  v_base := v_b.room_fee + v_b.min_order_total - v_b.discount + v_b.service_fee;
  select c into v_code
  from generate_series(1, 999) c
  where not exists (
    select 1 from public.bookings o
    where o.id <> v_b.id
      and o.status in ('awaiting_payment', 'awaiting_verification')
      and (o.room_fee + o.min_order_total - o.discount + o.service_fee) = v_base
      and o.unique_code = c
  )
  order by ((c - 1 - abs(hashtext(v_b.code)) % 999) % 999 + 999) % 999
  limit 1;
  if v_code is null then raise exception 'unique_code_exhausted'; end if;

  v_same_day := (v_b.starts_at at time zone 'Asia/Jakarta')::date = (v_b.created_at at time zone 'Asia/Jakarta')::date;
  v_deadline := least(
    now() + make_interval(mins => case when v_same_day then v_set.payment_window_same_day_minutes
                                       else v_set.payment_window_minutes end),
    v_b.starts_at
  );

  update public.bookings set
    status = 'awaiting_payment', accepted_at = now(), unique_code = v_code,
    total_amount = v_base - v_code, payment_deadline = v_deadline
  where id = v_b.id returning * into v_b;

  perform public.notify_user(v_b.renter_id, 'booking_accepted', 'Booking ' || v_b.code || ' diterima',
    'Bayar sebelum batas waktu agar slot tidak dilepas.', v_b.id);
  return v_b;
end $$;

create function public.submit_payment_proof(
  p_booking_id uuid,
  p_proof_path text,
  p_proof_hash text,
  p_transferred_amount integer,
  p_sender_bank text,
  p_sender_account_name text
) returns public.payments
language plpgsql security definer set search_path = ''
as $$
declare
  v_b public.bookings;
  v_p public.payments;
  v_set public.platform_settings;
begin
  select * into v_b from public.bookings where id = p_booking_id for update;
  if not found or v_b.renter_id <> (select auth.uid()) then raise exception 'forbidden'; end if;
  if v_b.status <> 'awaiting_payment' then raise exception 'invalid_status'; end if;
  if v_b.payment_deadline is not null and now() > v_b.payment_deadline then raise exception 'payment_expired'; end if;
  if length(btrim(coalesce(p_sender_account_name, ''))) < 3 then raise exception 'sender_name_required'; end if;
  if btrim(coalesce(p_sender_bank, '')) = '' then raise exception 'sender_bank_required'; end if;
  if coalesce(p_proof_path, '') = '' or coalesce(p_proof_hash, '') = '' then raise exception 'proof_required'; end if;
  if exists (select 1 from public.payments where proof_hash = p_proof_hash and status <> 'rejected') then
    raise exception 'duplicate_proof';
  end if;
  select * into v_set from public.platform_settings;

  insert into public.payments (booking_id, proof_path, proof_hash, transferred_amount, sender_bank, sender_account_name)
  values (p_booking_id, p_proof_path, p_proof_hash, p_transferred_amount, p_sender_bank, btrim(p_sender_account_name))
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

create function public.verify_payment(
  p_payment_id uuid,
  p_accept boolean,
  p_reject_reason text default null
) returns public.bookings
language plpgsql security definer set search_path = ''
as $$
declare
  v_p public.payments;
  v_b public.bookings;
  v_set public.platform_settings;
  v_venue public.venues;
  v_partner public.profiles;
  v_rejected integer;
  v_gross integer;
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
    select count(*) into v_rejected from public.payments where booking_id = v_b.id and status = 'rejected';
    perform public.log_admin('reject_payment', 'payments', v_p.id::text, p_reject_reason);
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

  update public.payments set status = 'valid', admin_id = (select auth.uid()), verified_at = now()
    where id = v_p.id;
  update public.bookings set
    status = 'paid', paid_at = now(), payment_paused_remaining_seconds = null,
    cancel_deadline = starts_at - make_interval(hours => v_set.cancel_deadline_hours)
  where id = v_b.id returning * into v_b;

  v_gross := v_b.room_fee + v_b.min_order_total - v_b.discount;
  select * into v_partner from public.profiles where id = v_venue.partner_id;
  insert into public.payouts (
    booking_id, partner_id, gross, partner_fee, net, ready_at,
    recipient_bank, recipient_account_number, recipient_account_name
  ) values (
    v_b.id, v_partner.id, v_gross, v_set.partner_fee, v_gross - v_set.partner_fee,
    v_b.ends_at + make_interval(hours => v_set.payout_ready_after_end_hours),
    coalesce(v_partner.bank_name, ''), coalesce(v_partner.bank_account_number, ''),
    coalesce(v_partner.bank_account_name, '')
  );

  perform public.log_admin('accept_payment', 'payments', v_p.id::text);
  perform public.notify_user(v_b.renter_id, 'booking_paid', 'Booking ' || v_b.code || ' lunas',
    'Tunjukkan kode booking ke kasir. Kontak kafe kini terbuka.', v_b.id);
  perform public.notify_user(v_venue.partner_id, 'booking_paid', 'Booking ' || v_b.code || ' lunas',
    v_b.event_name || ' · siapkan ruangan.', v_b.id);
  return v_b;
end $$;

create function public.cancel_booking(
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

  v_was_paid := v_b.status = 'paid';
  if v_was_paid then
    if v_by = 'renter' then
      if now() <= v_b.starts_at - make_interval(hours => v_set.cancel_deadline_hours) then
        v_refund := v_b.total_amount - v_set.service_fee;
        if coalesce(p_refund_bank, '') = '' or length(coalesce(p_refund_account_number, '')) < 8
           or length(btrim(coalesce(p_refund_account_name, ''))) < 3 then
          raise exception 'refund_account_required';
        end if;
      end if;
    else
      v_refund := v_b.total_amount; -- 100%
    end if;
  end if;

  -- Bukti yang belum diverifikasi tidak boleh tertinggal di antrian admin.
  update public.payments set status = 'rejected', reject_reason = 'Booking dibatalkan', verified_at = now()
    where booking_id = v_b.id and status = 'pending';
  update public.bookings set status = 'cancelled', cancelled_by = v_by, cancel_reason = p_reason, cancelled_at = now()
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

create function public.submit_refund_account(
  p_booking_id uuid, p_bank text, p_account_number text, p_account_name text
) returns public.cancellations
language plpgsql security definer set search_path = ''
as $$
declare v_c public.cancellations;
begin
  if not exists (select 1 from public.bookings where id = p_booking_id and renter_id = (select auth.uid())) then
    raise exception 'forbidden';
  end if;
  select * into v_c from public.cancellations where booking_id = p_booking_id for update;
  if not found then raise exception 'not_found'; end if;
  if v_c.status = 'done' then raise exception 'invalid_status'; end if;
  if coalesce(p_bank, '') = '' or length(coalesce(p_account_number, '')) < 8
     or length(btrim(coalesce(p_account_name, ''))) < 3 then
    raise exception 'refund_account_required';
  end if;
  update public.cancellations set refund_bank = p_bank, refund_account_number = p_account_number,
    refund_account_name = btrim(p_account_name) where id = v_c.id returning * into v_c;
  return v_c;
end $$;

create function public.complete_refund(
  p_cancellation_id uuid, p_reference text, p_sent_from_bank text, p_sent_from_account_name text
) returns public.cancellations
language plpgsql security definer set search_path = ''
as $$
declare v_c public.cancellations; v_b public.bookings;
begin
  if not public.is_admin() then raise exception 'forbidden'; end if;
  select * into v_c from public.cancellations where id = p_cancellation_id for update;
  if not found then raise exception 'not_found'; end if;
  if v_c.status <> 'processing' then raise exception 'already_processed'; end if;
  if v_c.refund_account_number is null then raise exception 'refund_account_required'; end if;
  if length(btrim(coalesce(p_reference, ''))) < 4 then raise exception 'reference_required'; end if;
  update public.cancellations set status = 'done', transfer_reference = btrim(p_reference),
    sent_from_bank = p_sent_from_bank, sent_from_account_name = p_sent_from_account_name,
    admin_id = (select auth.uid()), completed_at = now()
  where id = v_c.id returning * into v_c;
  select * into v_b from public.bookings where id = v_c.booking_id;
  perform public.log_admin('complete_refund', 'cancellations', v_c.id::text, p_reference);
  perform public.notify_user(v_b.renter_id, 'refund_done', 'Refund ' || v_b.code || ' selesai',
    'Dana sudah ditransfer. Cek mutasi rekeningmu.', v_b.id);
  return v_c;
end $$;

-- ---------------------------------------------------------------------
-- Reschedule
-- ---------------------------------------------------------------------
create function public.request_reschedule(p_booking_id uuid, p_new_starts_at timestamptz)
returns public.reschedule_requests
language plpgsql security definer set search_path = ''
as $$
declare
  v_b public.bookings; v_room public.rooms; v_venue public.venues;
  v_set public.platform_settings; v_end timestamptz; v_r public.reschedule_requests;
  v_minutes integer;
begin
  select * into v_b from public.bookings where id = p_booking_id for update;
  if not found or v_b.renter_id <> (select auth.uid()) then raise exception 'forbidden'; end if;
  if v_b.status <> 'paid' then raise exception 'invalid_status'; end if;
  select * into v_set from public.platform_settings;
  if v_b.reschedule_count >= v_set.max_reschedules then raise exception 'reschedule_limit'; end if;
  if exists (select 1 from public.reschedule_requests where booking_id = v_b.id and status = 'pending') then
    raise exception 'reschedule_pending';
  end if;
  if now() > coalesce(v_b.cancel_deadline, v_b.starts_at) then raise exception 'reschedule_closed'; end if;

  v_end := p_new_starts_at + (v_b.ends_at - v_b.starts_at);
  select * into v_room from public.rooms where id = v_b.room_id;
  select * into v_venue from public.venues where id = v_b.venue_id;
  v_minutes := (extract(epoch from (v_end - p_new_starts_at)) / 60)::integer;
  if extract(minute from (p_new_starts_at at time zone 'Asia/Jakarta'))::integer % 30 <> 0
     or p_new_starts_at < now() + make_interval(mins => v_set.min_lead_minutes) then
    raise exception 'invalid_range';
  end if;
  if (p_new_starts_at at time zone 'Asia/Jakarta')::date <> (v_end at time zone 'Asia/Jakarta')::date
     or extract(isodow from p_new_starts_at at time zone 'Asia/Jakarta')::integer = any (v_venue.closed_weekdays)
     or public.local_minute(p_new_starts_at) < v_venue.open_minute
     or public.local_minute(v_end) > v_venue.close_minute then
    raise exception 'outside_hours';
  end if;
  if public.slot_taken(v_b.room_id, p_new_starts_at, v_end, v_b.id) then raise exception 'slot_taken'; end if;

  insert into public.reschedule_requests (
    booking_id, old_starts_at, old_ends_at, new_starts_at, new_ends_at, response_deadline
  ) values (
    v_b.id, v_b.starts_at, v_b.ends_at, p_new_starts_at, v_end,
    public.business_deadline(v_venue.open_minute, v_venue.close_minute, v_venue.closed_weekdays, now(),
                             v_set.partner_response_business_minutes)
  ) returning * into v_r;
  perform public.notify_user(v_venue.partner_id, 'reschedule_requested', 'Permintaan ubah jadwal ' || v_b.code,
    'Setujui atau tolak sebelum batas respons.', v_b.id);
  return v_r;
end $$;

create function public.respond_reschedule(p_request_id uuid, p_approve boolean)
returns public.reschedule_requests
language plpgsql security definer set search_path = ''
as $$
declare
  v_r public.reschedule_requests; v_b public.bookings; v_set public.platform_settings;
begin
  select * into v_r from public.reschedule_requests where id = p_request_id for update;
  if not found then raise exception 'not_found'; end if;
  select * into v_b from public.bookings where id = v_r.booking_id for update;
  if not public.is_partner_of_venue(v_b.venue_id) then raise exception 'forbidden'; end if;
  if v_r.status <> 'pending' then raise exception 'already_processed'; end if;
  if now() > v_r.response_deadline then raise exception 'response_expired'; end if;
  select * into v_set from public.platform_settings;
  if p_approve and public.slot_taken(v_b.room_id, v_r.new_starts_at, v_r.new_ends_at, v_b.id) then
    raise exception 'slot_taken';
  end if;
  update public.reschedule_requests set status = case when p_approve then 'approved' else 'rejected' end::public.reschedule_status,
    responded_at = now() where id = v_r.id returning * into v_r;
  if p_approve then
    update public.bookings set starts_at = v_r.new_starts_at, ends_at = v_r.new_ends_at,
      reschedule_count = reschedule_count + 1,
      cancel_deadline = v_r.new_starts_at - make_interval(hours => v_set.cancel_deadline_hours)
    where id = v_b.id;
    update public.payouts set ready_at = v_r.new_ends_at + make_interval(hours => v_set.payout_ready_after_end_hours)
      where booking_id = v_b.id and status = 'held';
  end if;
  perform public.notify_user(v_b.renter_id,
    case when p_approve then 'reschedule_approved' else 'reschedule_rejected' end::public.notification_type,
    case when p_approve then 'Jadwal ' || v_b.code || ' diubah' else 'Ubah jadwal ' || v_b.code || ' ditolak' end,
    case when p_approve then 'Jadwal baru berlaku. Batas pembatalan mengikuti jadwal baru.' else 'Jadwal lama tetap berlaku.' end,
    v_b.id);
  return v_r;
end $$;

-- ---------------------------------------------------------------------
-- Hari-H
-- ---------------------------------------------------------------------
create function public.check_in_booking(p_code text)
returns public.bookings
language plpgsql security definer set search_path = ''
as $$
declare v_b public.bookings; v_set public.platform_settings;
begin
  select * into v_b from public.bookings where upper(code) = upper(btrim(p_code)) for update;
  if not found then raise exception 'booking_not_found'; end if;
  if not public.is_partner_of_venue(v_b.venue_id) then raise exception 'forbidden'; end if;
  if v_b.status <> 'paid' then raise exception 'invalid_status'; end if;
  if v_b.checked_in_at is not null then raise exception 'already_checked_in'; end if;
  select * into v_set from public.platform_settings;
  if now() < v_b.starts_at - make_interval(mins => v_set.check_in_opens_before_minutes) then raise exception 'too_early'; end if;
  if now() > v_b.ends_at then raise exception 'too_late'; end if;
  update public.bookings set checked_in_at = now() where id = v_b.id returning * into v_b;
  return v_b;
end $$;

-- ---------------------------------------------------------------------
-- Sengketa
-- ---------------------------------------------------------------------
create function public.open_dispute(p_booking_id uuid, p_description text, p_evidence text[])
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
  insert into public.disputes (booking_id, reporter_id, reporter_role, description, evidence_paths)
    values (v_b.id, v_uid, v_role, btrim(p_description), p_evidence) returning * into v_d;
  if v_role = 'renter' then
    update public.payouts set held_by_dispute = true, status = 'held'
      where booking_id = v_b.id and status in ('held', 'ready');
    perform public.notify_user((select partner_id from public.venues where id = v_b.venue_id), 'dispute_opened',
      'Laporan masalah ' || v_b.code, 'Tanggapi dalam 24 jam. Dana ditahan sampai admin memutuskan.', v_b.id);
  end if;
  return v_d;
end $$;

create function public.respond_dispute(p_dispute_id uuid, p_response text, p_evidence text[])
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
  if length(btrim(coalesce(p_response, ''))) < 5 then raise exception 'description_required'; end if;
  update public.disputes set partner_response = btrim(p_response),
    partner_evidence_paths = coalesce(p_evidence, '{}'), partner_responded_at = now()
  where id = v_d.id returning * into v_d;
  return v_d;
end $$;

create function public.resolve_dispute(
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
  if v_renter_report and p_outcome not in ('release', 'full_refund', 'partial_refund') then raise exception 'invalid_outcome'; end if;
  if not v_renter_report and p_outcome not in ('noted', 'warning') then raise exception 'invalid_outcome'; end if;
  v_net := v_b.room_fee + v_b.min_order_total - v_b.discount - (select partner_fee from public.platform_settings);
  if p_outcome = 'partial_refund' and (coalesce(p_partial_refund, 0) <= 0 or p_partial_refund > v_net) then
    raise exception 'invalid_amount';
  end if;

  select * into v_p from public.payouts where booking_id = v_b.id for update;
  if v_renter_report and found then
    if p_outcome = 'full_refund' then
      update public.payouts set status = 'cancelled', held_by_dispute = false where id = v_p.id;
      v_refund := v_b.total_amount;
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
  end if;

  update public.disputes set status = 'resolved', outcome = p_outcome, partial_refund_amount = p_partial_refund,
    admin_note = p_note, admin_id = (select auth.uid()), resolved_at = now()
  where id = v_d.id returning * into v_d;
  perform public.log_admin('resolve_dispute', 'disputes', v_d.id::text, p_outcome::text);
  for v_who in select distinct x from unnest(array[v_d.reporter_id, case when v_renter_report then v_partner end]) x where x is not null loop
    perform public.notify_user(v_who, 'dispute_resolved', 'Laporan ' || v_b.code || ' diputuskan',
      'Keputusan admin: ' || p_outcome::text || '.', v_b.id);
  end loop;
  return v_d;
end $$;
