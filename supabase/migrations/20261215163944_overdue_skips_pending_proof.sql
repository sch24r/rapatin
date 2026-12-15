-- Penyewa yang sudah mengunggah bukti ganti rugi sebelum tenggat tidak boleh
-- ditandai menunggak hanya karena admin belum sempat memverifikasi. Bila bukti
-- ditolak dan tenggat sudah lewat, tunggakan ditandai pada putaran cron berikutnya.
create or replace function public.mark_overdue_disputes()
returns void
language plpgsql security definer set search_path = ''
as $$
declare v_d public.disputes; v_b public.bookings;
begin
  for v_d in select * from public.disputes
             where status = 'open' and not respond_overdue and now() > respond_by
               and ((reporter_role = 'renter' and partner_responded_at is null)
                 or (reporter_role = 'partner' and renter_responded_at is null)) for update skip locked loop
    update public.disputes set respond_overdue = true where id = v_d.id;
    select * into v_b from public.bookings where id = v_d.booking_id;
    perform public.notify_admins('dispute_overdue',
      case when v_d.reporter_role = 'renter' then 'Mitra' else 'Penyewa' end || ' tidak menanggapi ' || v_b.code,
      'Tenggat 24 jam lewat. Sengketa bisa diputuskan sekarang.', v_d.booking_id);
  end loop;
  -- Ganti rugi menunggak: 1 peringatan tambahan; guard_renter_blocked memblokir booking baru.
  for v_d in select * from public.disputes
             where damages_amount is not null and damages_paid < damages_amount and damages_waived_at is null
               and damages_overdue_at is null and now() > damages_due_at
               -- Bukti bayar yang masih menunggu verifikasi admin: penyewa sudah membayar tepat waktu.
               and not exists (select 1 from public.payments p where p.dispute_id = disputes.id and p.status = 'pending')
             for update skip locked loop
    update public.disputes set damages_overdue_at = now() where id = v_d.id;
    select * into v_b from public.bookings where id = v_d.booking_id;
    insert into public.renter_warnings (renter_id, booking_id, dispute_id, reason)
      values (v_b.renter_id, v_b.id, v_d.id, 'damages_unpaid');
    perform public.notify_user(v_b.renter_id, 'renter_warning', 'Ganti rugi belum dibayar',
      'Tenggat 3 hari lewat. Kamu tak bisa booking baru sampai ganti rugi dibayar.', v_b.id);
    perform public.notify_admins('damage_claim', 'Ganti rugi menunggak ' || v_b.code,
      'Penyewa diblokir dari booking baru sampai membayar atau dibebaskan.', v_b.id);
  end loop;
end $$;
revoke execute on function public.mark_overdue_disputes() from public, anon, authenticated;
