begin;
select plan(3);
-- Rating tempat = rata-rata ulasan tampil; tanpa ulasan = 0.
select is((select count(*)::int from public.venues v where rating_count <> (
  select count(*) from public.ratings r join public.bookings b on b.id = r.booking_id
  where b.venue_id = v.id and r.hidden_at is null)), 0, 'rating_count sama dengan jumlah ulasan tampil');
select is((select count(*)::int from public.venues v where rating <> coalesce((
  select round(avg(r.value)::numeric, 1) from public.ratings r join public.bookings b on b.id = r.booking_id
  where b.venue_id = v.id and r.hidden_at is null), 0)), 0, 'rating sama dengan rata-rata ulasan tampil');
select is((select count(*)::int from public.venues where rating_count = 0 and rating <> 0), 0, 'tempat tanpa ulasan berating 0');
select * from finish();
rollback;
