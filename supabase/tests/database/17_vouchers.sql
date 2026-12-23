-- Kode voucher: hak akses, klaim sekali, pakai sekali, potongan.
select * from no_plan();
create temp table ctx (k text primary key, v text);
grant all on ctx to public;
update public.promos set is_active = false;

select throws_ok(format($q$select tests.call(%L, $x$select public.save_voucher(null, 'HEMAT', 'Promo', 'amount', 15000, null, false, null, null, null, null, null)$x$)$q$, tests.renter(1)),
  'forbidden', 'hanya admin yang membuat voucher');
select throws_ok(format($q$select tests.call(%L, $x$select public.save_voucher(null, 'HEMAT', 'Promo', 'percent', 100, 5000, false, null, null, null, null, null)$x$)$q$, tests.admin()),
  'voucher_invalid', 'persen maksimal 99');
select throws_ok(format($q$select tests.call(%L, $x$select public.save_voucher(null, 'HEMAT', 'Promo', 'amount', 5000, null, false, now(), now() + interval '2 days', 3, null, null)$x$)$q$, tests.admin()),
  'voucher_invalid', 'batas hari tak melebihi masa voucher');
select throws_ok(format($q$select tests.call(%L, $x$select public.save_voucher(null, 'HEMAT', '  ', 'amount', 5000, null, false, null, null, null, null, null)$x$)$q$, tests.admin()),
  'voucher_invalid', 'nama wajib diisi');
insert into ctx select 'v', tests.as_user(tests.admin(), $q$select (public.save_voucher(null, 'hemat', 'Promo', 'amount', 15000, null, false, null, null, null, null, null)).id$q$);

select is(tests.as_user(tests.renter(1), $q$select count(*) from public.vouchers$q$), '0', 'kode belum diklaim tak terlihat');
select lives_ok(format($q$select tests.call(%L, $x$select public.claim_voucher(' Hemat ')$x$)$q$, tests.renter(1)), 'klaim');
select throws_ok(format($q$select tests.call(%L, $x$select public.claim_voucher('HEMAT')$x$)$q$, tests.renter(1)), 'voucher_claimed', 'klaim sekali');
select is(tests.as_user(tests.renter(1), $q$select count(*) from public.vouchers$q$), '1', 'terlihat setelah diklaim');
select is(tests.as_user(tests.renter(2), $q$select count(*) from public.vouchers$q$), '0', 'penyewa lain tak melihat');
select throws_ok(format($q$select tests.call(%L, $x$insert into public.voucher_claims (voucher_id, user_id) values (%L, %L)$x$)$q$,
  tests.renter(2), (select v from ctx where k='v'), tests.renter(2)), '42501', null, 'klaim hanya lewat RPC');

create function pg_temp.pakai(p_day int) returns uuid language plpgsql as $$
begin
  return tests.as_user(tests.renter(1), format(
    $q$select (public.create_booking_with_voucher(%L, %L, %L, tests.at(%s,18), tests.at(%s,20), 20, 'Rapat', null, true)).id$q$,
    (select v from ctx where k='v'), tests.id(2,1), tests.id(4,2), p_day, p_day))::uuid;
end $$;

insert into ctx select 'b', pg_temp.pakai(10)::text;
select is((select voucher_discount from public.bookings where id = (select v::uuid from ctx where k='b')), 15000, 'potongan tersimpan');
select is((select total_amount from public.bookings where id = (select v::uuid from ctx where k='b')),
  (select room_fee + min_order_total + service_fee - 15000 from public.bookings where id = (select v::uuid from ctx where k='b')), 'total dipotong');
select throws_ok($q$select pg_temp.pakai(11)$q$, 'voucher_used', 'sekali pakai');

select tests.accept((select v::uuid from ctx where k='b'));
select is((select total_amount from public.bookings where id = (select v::uuid from ctx where k='b')),
  (select room_fee + min_order_total + service_fee - 15000 - unique_code from public.bookings where id = (select v::uuid from ctx where k='b')), 'kode unik tetap memperhitungkan voucher');
select tests.verify(tests.pay((select v::uuid from ctx where k='b'), 'v1'));
select is((select gross from public.payouts where booking_id = (select v::uuid from ctx where k='b')),
  (select room_fee + min_order_total from public.bookings where id = (select v::uuid from ctx where k='b')), 'payout mitra tak berkurang');

select lives_ok(format($q$select tests.call(%L, $x$select public.set_voucher_active(%L, false)$x$)$q$, tests.admin(), (select v from ctx where k='v')), 'toggle off');
select throws_ok(format($q$select tests.call(%L, $x$select public.claim_voucher('HEMAT')$x$)$q$, tests.renter(2)), 'voucher_inactive', 'mati → tak bisa diklaim');

insert into ctx select 'q', tests.as_user(tests.admin(), $q$select (public.save_voucher(null, 'KUOTA', 'Promo Kuota', 'amount', 5000, null, false, null, null, null, null, 1)).id$q$);
select lives_ok(format($q$select tests.call(%L, $x$select public.claim_voucher('KUOTA')$x$)$q$, tests.renter(1)), 'klaim dalam kuota');
select throws_ok(format($q$select tests.call(%L, $x$select public.claim_voucher('KUOTA')$x$)$q$, tests.renter(2)), 'voucher_quota_full', 'kuota habis');

create function pg_temp.coba(p_code text, p_value int, p_min int) returns void language plpgsql as $$
declare v uuid;
begin
  v := tests.as_user(tests.admin(), format(
    $q$select (public.save_voucher(null, %L, 'Promo ' || %L, 'amount', %s, null, false, null, null, null, %L, null)).id$q$, p_code, p_code, p_value, p_min));
  perform tests.as_user(tests.renter(1), format($q$select (public.claim_voucher(%L)).voucher_id$q$, p_code));
  perform tests.as_user(tests.renter(1), format(
    $q$select (public.create_booking_with_voucher(%L, %L, %L, tests.at(20,18), tests.at(20,20), 20, 'Rapat', null, true)).id$q$,
    v, tests.id(2,1), tests.id(4,2)));
end $$;
select throws_ok($q$select pg_temp.coba('BESAR', 100000000, null)$q$, 'voucher_too_large', 'potongan melebihi harga → ditolak');
select throws_ok($q$select pg_temp.coba('MINIMUM', 5000, 100000000)$q$, 'voucher_min_spend', 'di bawah minimum belanja');

select throws_ok(format($q$select tests.call(%L, $x$select public.save_voucher(null, 'LAIN', 'promo', 'amount', 5000, null, false, null, null, null, null, null)$x$)$q$, tests.admin()),
  'voucher_name_taken', 'nama unik tanpa beda huruf besar');
select throws_ok(format($q$select tests.call(%L, $x$select public.delete_voucher(%L)$x$)$q$, tests.renter(1), (select v from ctx where k = 'q')),
  'forbidden', 'hanya admin yang menghapus');
select lives_ok(format($q$select tests.call(%L, $x$select public.delete_voucher(%L)$x$)$q$, tests.admin(), (select v from ctx where k = 'q')), 'hapus');
select throws_ok(format($q$select tests.call(%L, $x$select public.claim_voucher('KUOTA')$x$)$q$, tests.renter(2)), 'voucher_not_found', 'terhapus → tak bisa diklaim');
select lives_ok(format($q$select tests.call(%L, $x$select public.save_voucher(null, 'BARU', 'Promo Kuota', 'amount', 5000, null, false, null, null, null, null, null)$x$)$q$, tests.admin()), 'nama bisa dipakai ulang');
select * from finish();
rollback;
