-- QRIS (CRC16, validasi, set/hapus) dan jam operasional (paritas dengan Dart).
select * from no_plan();
create temp table ctx (k text primary key, v text);

select is(public.qris_crc16('123456789'), '29B1', 'CRC16-CCITT vektor baku');
insert into ctx select 'qris', qris_emv from public.payment_settings;
select is(public.qris_validate_static((select v from ctx where k='qris')), null, 'QRIS seed valid');
select matches(public.qris_validate_static(replace((select v from ctx where k='qris'), 'RAPATIN', 'RAPATAN')), 'CRC', 'QRIS dimodifikasi → CRC salah');
select matches(public.qris_validate_static(''), 'kosong', 'kosong ditolak');
select isnt(public.qris_validate_static('hello'), null, 'sampah ditolak');
-- Dinamis (tag 01 = 12 dengan CRC benar) ditolak sebagai statis
select matches(
  public.qris_validate_static((select regexp_replace(left(v, length(v) - 4), '010211', '010212') || public.qris_crc16(regexp_replace(left(v, length(v) - 4), '010211', '010212')) from ctx where k='qris')),
  'statis', 'QRIS dinamis ditolak');

-- Hak akses
select throws_ok(format($q$select tests.call(%L, $x$select public.set_qris(%L)$x$)$q$, tests.renter(1), (select v from ctx where k='qris')), 'forbidden', 'penyewa tidak bisa mengganti QRIS');
select throws_ok(format($q$select tests.call(%L, $x$select public.set_qris(%L)$x$)$q$, tests.partner(1), (select v from ctx where k='qris')), 'forbidden', 'mitra tidak bisa mengganti QRIS');
select throws_ok(format($q$select tests.call(%L, $x$select public.set_qris('bukan qris')$x$)$q$, tests.admin()), 'P0001', null, 'QRIS tidak valid ditolak admin');

-- Hapus → unggah ulang
select lives_ok(format($q$select tests.call(%L, $x$select public.clear_qris()$x$)$q$, tests.admin()), 'admin menghapus QRIS');
select is(tests.as_user(tests.renter(1), 'select qris_emv from public.get_qris()'), null, 'penyewa: QRIS belum tersedia');
select throws_ok($q$select tests.new_booking(1, 10, 10)$q$, 'qris_unavailable', 'booking diblokir tanpa QRIS');
select lives_ok(format($q$select tests.call(%L, $x$select public.set_qris(%L)$x$)$q$, tests.admin(), (select v from ctx where k='qris')), 'admin menyimpan QRIS');
select is((select merchant_name from public.payment_settings), 'RAPATIN COFFEE', 'nama merchant dibaca dari tag 59');
select is((select nmid from public.payment_settings), 'ID1026012345678', 'NMID dibaca dari template merchant');
select lives_ok(format($q$select tests.call(%L, $x$select public.set_disbursement_account('BCA', '1234567890', 'PT Rapatin Digital')$x$)$q$, tests.admin()), 'rekening transfer keluar');

-- Jam operasional (paritas test Dart BusinessHours)
select is(public.business_deadline(600, 1320, '{}', timestamptz '2026-12-07 11:00+07', 60), timestamptz '2026-12-07 12:00+07', 'jam buka: +60 menit');
select is(public.business_deadline(600, 1320, '{}', timestamptz '2026-12-07 23:30+07', 60), timestamptz '2026-12-08 11:00+07', 'malam: lanjut besok saat buka');
select is(public.business_deadline(600, 1320, '{}', timestamptz '2026-12-07 07:00+07', 60), timestamptz '2026-12-07 11:00+07', 'sebelum buka: mulai jam buka');
select is(public.business_deadline(600, 1320, '{}', timestamptz '2026-12-07 21:30+07', 60), timestamptz '2026-12-08 10:30+07', 'melewati tutup: sisa besok');
select is(public.business_deadline(600, 1320, '{1}', timestamptz '2026-12-06 21:30+07', 60), timestamptz '2026-12-08 10:30+07', 'hari libur dilewati');

select * from finish();
rollback;
