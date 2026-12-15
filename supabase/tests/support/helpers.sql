-- Helper pgTAP: menjalankan SQL sebagai pengguna tertentu (peran `authenticated`).
-- Dipakai scripts/test_sql.sh (digabung di depan tiap berkas uji).
begin;
create extension if not exists pgtap;
create schema if not exists tests;

-- Jalankan p_sql sebagai p_uid; kembalikan kolom pertama baris pertama (teks).
create or replace function tests.as_user(p_uid uuid, p_sql text) returns text
language plpgsql as $$
declare r text;
begin
  perform set_config('request.jwt.claim.sub', coalesce(p_uid::text, ''), true);
  execute 'set local role authenticated';
  execute format(
    'select (select value from jsonb_each_text(to_jsonb(t)) limit 1) from (%s) t limit 1', p_sql
  ) into r;
  execute 'reset role';
  return r;
end $$;

-- Jalankan p_sql sebagai p_uid tanpa hasil (untuk throws_ok / lives_ok).
create or replace function tests.call(p_uid uuid, p_sql text) returns void
language plpgsql as $$
begin
  perform set_config('request.jwt.claim.sub', coalesce(p_uid::text, ''), true);
  execute 'set local role authenticated';
  execute p_sql;
  execute 'reset role';
end $$;

-- Jalankan DML sebagai p_uid; kembalikan jumlah baris yang berubah (RLS bisa membuatnya 0).
create or replace function tests.dml(p_uid uuid, p_sql text) returns int
language plpgsql as $$
declare n int;
begin
  perform set_config('request.jwt.claim.sub', coalesce(p_uid::text, ''), true);
  execute 'set local role authenticated';
  execute p_sql;
  get diagnostics n = row_count;
  execute 'reset role';
  return n;
end $$;

-- ID seed (lihat lib/data/dummy/ids.dart).
create or replace function tests.id(kind int, n int) returns uuid language sql immutable as $$
  select (lpad(to_hex(kind), 8, '0') || '-0000-4000-8000-' || lpad(to_hex(n), 12, '0'))::uuid
$$;
create or replace function tests.admin() returns uuid language sql immutable as $$ select tests.id(1, 1) $$;
create or replace function tests.partner(n int) returns uuid language sql immutable as $$ select tests.id(1, 1 + n) $$; -- 1..5
create or replace function tests.renter(n int) returns uuid language sql immutable as $$ select tests.id(1, 9 + n) $$;   -- 1..4
-- Waktu WIB: hari ini + d hari + h jam.
create or replace function tests.at(d int, h numeric) returns timestamptz language sql stable as $$
  select (date_trunc('day', now() at time zone 'Asia/Jakarta') + make_interval(days => d, hours => floor(h)::int, mins => ((h - floor(h)) * 60)::int)) at time zone 'Asia/Jakarta'
$$;

grant usage on schema tests to public;

-- Pintasan alur (semua lewat RPC sebagai pengguna sungguhan).
-- Ruang VIP King Kong = id(4,2); organisasi penyewa n = id(2,n).
create or replace function tests.new_booking(
  p_renter int, p_day int, p_hour numeric, p_hours numeric default 2, p_guests int default 20
) returns uuid language plpgsql as $$
begin
  return tests.as_user(tests.renter(p_renter), format(
    'select (public.create_booking(%L, %L, tests.at(%s,%s), tests.at(%s,%s), %s, %L, null, true)).id',
    tests.id(2, p_renter), tests.id(4, 2), p_day, p_hour, p_day, p_hour + p_hours, p_guests, 'Rapat'))::uuid;
end $$;

create or replace function tests.accept(p_booking uuid) returns void language plpgsql as $$
begin
  perform tests.as_user(tests.partner(1), format('select (public.respond_booking(%L, true)).id', p_booking));
end $$;

create or replace function tests.pay(p_booking uuid, p_seed text, p_renter int default 1) returns uuid language plpgsql as $$
begin
  return tests.as_user(tests.renter(p_renter), format(
    $q$select (public.submit_payment_proof(%L, %L, %L, 'BCA', 'Alden Pratama')).id$q$,
    p_booking, 'payment-proofs/' || p_seed, md5(p_seed)))::uuid;
end $$;

-- p_amount null = admin mengisi seluruh sisa tagihan.
create or replace function tests.verify(p_payment uuid, p_accept boolean default true, p_amount integer default null)
returns void language plpgsql as $$
begin
  perform tests.as_user(tests.admin(), format(
    $q$select (public.verify_payment(%L, %L, %L, case when %L then coalesce(%L::integer,
      (select b.total_amount - b.paid_amount from public.bookings b join public.payments p on p.booking_id = b.id where p.id = %L)) end)).id$q$,
    p_payment, p_accept, case when p_accept then null else 'Buram' end, p_accept, p_amount, p_payment));
end $$;

create or replace function tests.paid_booking(p_day int, p_hour numeric, p_seed text, p_renter int default 1) returns uuid
language plpgsql as $$
declare b uuid := tests.new_booking(p_renter, p_day, p_hour);
begin
  perform tests.accept(b);
  perform tests.verify(tests.pay(b, p_seed, p_renter));
  return b;
end $$;
