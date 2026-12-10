-- Harga ruang minimum = biaya mitra (platform_settings.partner_fee, 20.000).
-- Payout dibuat saat pembayaran diverifikasi sebagai gross − partner_fee dan
-- payouts.net harus >= 0. Booking dengan gross di bawah biaya mitra membuat
-- verify_payment gagal (payouts_net_check) dan pembayaran tersangkut.
-- Ditegakkan di dua tempat; keduanya hanya untuk pengguna login (seed/admin
-- SQL tidak terkena) dan data lama tidak diubah:
--  1. rooms: sewa per jam baru/yang diubah tak boleh < biaya mitra.
--  2. bookings: gross (sewa + min order − diskon) tak boleh < biaya mitra,
--     termasuk bila diskon promo menurunkannya.
create function public.guard_room_rate()
returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  if (select auth.uid()) is not null
     and (tg_op = 'INSERT' or new.hourly_rate is distinct from old.hourly_rate)
     and new.hourly_rate < (select partner_fee from public.platform_settings) then
    raise exception 'min_rate';
  end if;
  return new;
end $$;
create trigger rooms_guard_rate before insert or update of hourly_rate on public.rooms
  for each row execute function public.guard_room_rate();

create function public.guard_booking_gross()
returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  if (select auth.uid()) is not null
     and new.room_fee + new.min_order_total - new.discount
         < (select partner_fee from public.platform_settings) then
    raise exception 'below_minimum';
  end if;
  return new;
end $$;
create trigger bookings_guard_gross before insert on public.bookings
  for each row execute function public.guard_booking_gross();

revoke execute on function public.guard_room_rate() from public, anon, authenticated;
revoke execute on function public.guard_booking_gross() from public, anon, authenticated;
