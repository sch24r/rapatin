-- =====================================================================
-- 0005 — Job terjadwal. Setara InMemoryBackend.tick(). Idempoten.
-- =====================================================================

create function public.run_scheduled_jobs()
returns void
language plpgsql security definer set search_path = ''
as $$
declare
  v_set public.platform_settings;
  v_b public.bookings;
  v_venue public.venues;
  v_r public.reschedule_requests;
  v_p public.payouts;
begin
  select * into v_set from public.platform_settings;

  for v_b in
    select * from public.bookings
    where status in ('pending_confirmation', 'awaiting_payment', 'paid')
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

-- Hanya dijalankan pg_cron / service role, bukan klien.
revoke execute on function public.run_scheduled_jobs() from public, anon, authenticated;

-- pg_cron: di Supabase tersedia (Database → Extensions). Bila tidak tersedia
-- (mis. Postgres biasa untuk pengujian), jadwal dilewati dan job dipanggil manual.
do $$
begin
  if exists (select 1 from pg_available_extensions where name = 'pg_cron') then
    create extension if not exists pg_cron;
    perform cron.schedule('rapatin-scheduled-jobs', '* * * * *', 'select public.run_scheduled_jobs()');
  else
    raise notice 'pg_cron tidak tersedia; jalankan public.run_scheduled_jobs() secara berkala.';
  end if;
end $$;
