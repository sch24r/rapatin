-- Alur booking lewat RPC (paritas dengan test/data/in_memory_backend_test.dart).
select * from no_plan();
create temp table ctx (k text primary key, v text);
grant all on ctx to public;

select is((select count(*)::int from public.bookings), 17, 'seed: 17 booking');
select is((select count(distinct status)::int from public.bookings), 10, 'seed: 10 status terwakili');

-- QRIS kosong memblokir booking
insert into ctx select 'qris', qris_emv from public.payment_settings;
update public.payment_settings set qris_emv = null;
select throws_ok(format($q$select tests.new_booking(1, 10, 10)$q$), 'qris_unavailable', 'QRIS kosong → tidak bisa booking');
update public.payment_settings set qris_emv = (select v from ctx where k = 'qris');

-- Hak akses pembuatan
select throws_ok(format($q$select tests.call(%L, $x$select public.create_booking(%L, %L, tests.at(10,10), tests.at(10,12), 20, 'X', null, true)$x$)$q$,
  tests.partner(1), tests.id(2,1), tests.id(4,2)), 'forbidden', 'mitra tidak boleh membuat booking');
select throws_ok(format($q$select tests.call(%L, $x$select public.create_booking(%L, %L, tests.at(10,10), tests.at(10,12), 20, 'X', null, true)$x$)$q$,
  tests.renter(2), tests.id(2,1), tests.id(4,2)), 'forbidden', 'organisasi milik orang lain ditolak');
select throws_ok(format($q$select tests.call(%L, $x$select public.create_booking(%L, %L, tests.at(10,10), tests.at(10,12), 20, 'X', null, false)$x$)$q$,
  tests.renter(1), tests.id(2,1), tests.id(4,2)), 'rules_not_accepted', 'aturan kafe wajib disetujui');

-- Validasi rentang
select throws_ok(format($q$select tests.new_booking(1, 10, 10.25)$q$), 'invalid_range', 'jam harus kelipatan 30 menit');
select throws_ok(format($q$select tests.new_booking(1, 10, 10, 0.5)$q$), 'invalid_range', 'durasi minimal 1 jam');
select throws_ok(format($q$select tests.new_booking(1, 10, 10, 4)$q$), 'invalid_range', 'durasi maks 3 jam (VIP default)');
select throws_ok(format($q$select tests.new_booking(1, 10, 9.5)$q$), 'outside_hours', 'sebelum jam buka (10.00)');
select throws_ok(format($q$select tests.new_booking(1, 10, 21, 2)$q$), 'outside_hours', 'melewati jam tutup (22.00)');
select throws_ok(format($q$select tests.new_booking(1, 10, 10, 2, 99)$q$), 'capacity', 'kapasitas VIP maks 40');

-- Booking, terima, bayar, lunas
insert into ctx select 'b1', tests.new_booking(1, 10, 10)::text;
select is((select status::text from public.bookings where id = (select v::uuid from ctx where k='b1')), 'pending_confirmation', 'booking baru menunggu konfirmasi');
select matches((select code from public.bookings where id = (select v::uuid from ctx where k='b1')), '^RPT-\d{4}$', 'kode booking RPT-xxxx');
select is((select unique_code from public.bookings where id = (select v::uuid from ctx where k='b1')), 0, 'kode unik dibuat saat diterima');
select is((select count(*)::int from public.notifications where type='booking_requested' and booking_id=(select v::uuid from ctx where k='b1')), 1, 'mitra dinotifikasi');

-- slot & jeda 30 menit (booking baru belum menahan slot; setelah diterima baru)
select throws_ok(format($q$select tests.call(%L, $x$select public.respond_booking(%L, true)$x$)$q$, tests.partner(2), (select v from ctx where k='b1')),
  'forbidden', 'mitra lain tidak boleh merespons');
select tests.accept((select v::uuid from ctx where k='b1'));
select is((select status::text from public.bookings where id=(select v::uuid from ctx where k='b1')), 'awaiting_payment', 'diterima → menunggu bayar');
select cmp_ok((select unique_code from public.bookings where id=(select v::uuid from ctx where k='b1')), '>=', 1, 'kode unik ≥ 1');
select is((select total_amount from public.bookings where id=(select v::uuid from ctx where k='b1')),
  (select room_fee + min_order_total - discount + service_fee - unique_code from public.bookings where id=(select v::uuid from ctx where k='b1')), 'total = dasar − kode unik');
select cmp_ok((select payment_deadline from public.bookings where id=(select v::uuid from ctx where k='b1')), '<=', now() + interval '121 minutes', 'batas bayar ≤ 120 menit');
select throws_ok(format($q$select tests.new_booking(1, 10, 12)$q$), 'slot_taken', '12.00 bentrok (jeda 30 menit)');
select lives_ok(format($q$select tests.new_booking(1, 10, 12.5)$q$), '12.30 aman');
select throws_ok(format($q$select tests.new_booking(1, 10, 11)$q$), 'slot_taken', 'tumpang tindih ditolak');

-- Bukti
select throws_ok(format($q$select tests.call(%L, $x$select public.submit_payment_proof(%L, 'p/a', 'h-a', 'BCA', ' ')$x$)$q$, tests.renter(1), (select v from ctx where k='b1')),
  'sender_name_required', 'nama pengirim wajib');
select throws_ok(format($q$select tests.call(%L, $x$select public.submit_payment_proof(%L, 'p/a', 'h-a', 'BCA', 'Alden')$x$)$q$, tests.renter(2), (select v from ctx where k='b1')),
  'forbidden', 'penyewa lain tidak boleh unggah');
insert into ctx select 'pay1', tests.pay((select v::uuid from ctx where k='b1'), 'bukti-1')::text;
select is((select status::text from public.bookings where id=(select v::uuid from ctx where k='b1')), 'awaiting_verification', 'bukti terkirim → menunggu verifikasi');
select is((select payment_paused_remaining_seconds is not null from public.bookings where id=(select v::uuid from ctx where k='b1')), true, 'waktu bayar dibekukan');
select is((select sender_account_name from public.payments where id=(select v::uuid from ctx where k='pay1')), 'Alden Pratama', 'nama rekening pengirim tersimpan');
-- duplikat bukti
insert into ctx select 'b2', tests.new_booking(1, 11, 10)::text;
select tests.accept((select v::uuid from ctx where k='b2'));
select throws_ok(format($q$select tests.call(%L, $x$select public.submit_payment_proof(%L, 'p/dup', %L, 'BCA', 'Alden')$x$)$q$,
  tests.renter(1), (select v from ctx where k='b2'), md5('bukti-1')), 'duplicate_proof', '1 struk tidak untuk 2 pesanan');

-- Verifikasi
select throws_ok(format($q$select tests.call(%L, $x$select public.verify_payment(%L, true, null, 1)$x$)$q$, tests.renter(1), (select v from ctx where k='pay1')),
  'forbidden', 'penyewa tidak boleh verifikasi');
select tests.verify((select v::uuid from ctx where k='pay1'));
select is((select status::text from public.bookings where id=(select v::uuid from ctx where k='b1')), 'paid', 'verifikasi → lunas');
select is((select cancel_deadline from public.bookings where id=(select v::uuid from ctx where k='b1')),
          (select starts_at - interval '24 hours' from public.bookings where id=(select v::uuid from ctx where k='b1')), 'batas batal = H-1');
select is((select status::text from public.payouts where booking_id=(select v::uuid from ctx where k='b1')), 'held', 'payout dibuat ditahan');
select is((select recipient_account_name from public.payouts where booking_id=(select v::uuid from ctx where k='b1')), 'Mamed Santoso', 'snapshot nama rekening mitra');
select throws_ok(format($q$select tests.verify(%L)$q$, (select v from ctx where k='pay1')), 'already_processed', 'verifikasi dua kali ditolak');

-- Bukti ditolak: 30 menit, maks 2 unggah ulang
insert into ctx select 'b3', tests.new_booking(1, 12, 10)::text;
select tests.accept((select v::uuid from ctx where k='b3'));
select tests.verify(tests.pay((select v::uuid from ctx where k='b3'), 'r1'), false);
select is((select status::text from public.bookings where id=(select v::uuid from ctx where k='b3')), 'awaiting_payment', 'ditolak → kembali menunggu bayar');
select cmp_ok((select payment_deadline from public.bookings where id=(select v::uuid from ctx where k='b3')), '<=', now() + interval '31 minutes', 'unggah ulang 30 menit');
select tests.verify(tests.pay((select v::uuid from ctx where k='b3'), 'r2'), false);
select tests.verify(tests.pay((select v::uuid from ctx where k='b3'), 'r3'), false);
select is((select status::text from public.bookings where id=(select v::uuid from ctx where k='b3')), 'expired', 'penolakan ke-3 → kedaluwarsa');

-- Pembatalan: lunas ≥ H-1 → refund total − 3000
select throws_ok(format($q$select tests.call(%L, $x$select public.cancel_booking(%L, 'x')$x$)$q$, tests.renter(1), (select v from ctx where k='b1')),
  'refund_account_required', 'rekening refund wajib');
select lives_ok(format($q$select tests.call(%L, $x$select public.cancel_booking(%L, 'Acara batal', 'BCA', '8830012345', 'Alden Pratama')$x$)$q$, tests.renter(1), (select v from ctx where k='b1')), 'batal ≥ H-1');
select is((select refund_amount from public.cancellations where booking_id=(select v::uuid from ctx where k='b1')),
  (select total_amount - 3000 from public.bookings where id=(select v::uuid from ctx where k='b1')), 'refund = total − Rp3.000');
select is((select status::text from public.payouts where booking_id=(select v::uuid from ctx where k='b1')), 'cancelled', 'payout dibatalkan');
select throws_ok(format($q$select tests.call(%L, $x$select public.complete_refund(%L, 'TRF-1', 'BCA', 'PT Rapatin')$x$)$q$, tests.renter(1),
  (select id::text from public.cancellations where booking_id=(select v::uuid from ctx where k='b1'))), 'forbidden', 'penyewa tidak boleh menyelesaikan refund');
select lives_ok(format($q$select tests.call(%L, $x$select public.complete_refund(%L, 'TRF-1234', 'BCA', 'PT Rapatin Digital')$x$)$q$, tests.admin(),
  (select id::text from public.cancellations where booking_id=(select v::uuid from ctx where k='b1'))), 'admin menyelesaikan refund');
select is((select sent_from_account_name from public.cancellations where booking_id=(select v::uuid from ctx where k='b1')), 'PT Rapatin Digital', 'akun pengirim Rapatin tercatat');

-- Batal sebelum lunas: bebas
insert into ctx select 'b4', tests.new_booking(1, 13, 10)::text;
select lives_ok(format($q$select tests.call(%L, $x$select public.cancel_booking(%L)$x$)$q$, tests.renter(1), (select v from ctx where k='b4')), 'batal sebelum lunas bebas');
select is((select count(*)::int from public.cancellations where booking_id=(select v::uuid from ctx where k='b4')), 0, 'tanpa baris refund');

-- Lewat H-1: tanpa refund, payout tetap
insert into ctx select 'b5', tests.paid_booking(14, 10, 'late-1')::text;
update public.bookings set starts_at = now() + interval '23 hours', ends_at = now() + interval '25 hours' where id = (select v::uuid from ctx where k='b5');
select lives_ok(format($q$select tests.call(%L, $x$select public.cancel_booking(%L)$x$)$q$, tests.renter(1), (select v from ctx where k='b5')), 'batal lewat H-1 tetap bisa');
select is((select refund_amount from public.cancellations where booking_id=(select v::uuid from ctx where k='b5')), 0, 'dana hangus');
select isnt((select status::text from public.payouts where booking_id=(select v::uuid from ctx where k='b5')), 'cancelled', 'payout mitra tetap');

-- Mitra batal setelah lunas: 100% + penalti
insert into ctx select 'b6', tests.paid_booking(15, 10, 'pc-1')::text;
select throws_ok(format($q$select tests.call(%L, $x$select public.cancel_booking(%L)$x$)$q$, tests.partner(1), (select v from ctx where k='b6')), 'reason_required', 'mitra wajib alasan');
select lives_ok(format($q$select tests.call(%L, $x$select public.cancel_booking(%L, 'Renovasi')$x$)$q$, tests.partner(1), (select v from ctx where k='b6')), 'mitra batal');
select is((select refund_amount from public.cancellations where booking_id=(select v::uuid from ctx where k='b6')),
  (select total_amount from public.bookings where id=(select v::uuid from ctx where k='b6')), 'refund 100%');
select is((select count(*)::int from public.partner_penalties where booking_id=(select v::uuid from ctx where k='b6')), 1, 'penalti tercatat');

-- Force majeure: hanya admin, tanpa penalti
insert into ctx select 'b7', tests.paid_booking(16, 10, 'fm-1')::text;
select throws_ok(format($q$select tests.call(%L, $x$select public.cancel_booking(%L, 'Banjir', null, null, null, true)$x$)$q$, tests.partner(1), (select v from ctx where k='b7')), 'forbidden', 'force majeure hanya admin');
select lives_ok(format($q$select tests.call(%L, $x$select public.cancel_booking(%L, 'Banjir', null, null, null, true)$x$)$q$, tests.admin(), (select v from ctx where k='b7')), 'admin force majeure');
select is((select count(*)::int from public.partner_penalties where booking_id=(select v::uuid from ctx where k='b7')), 0, 'tanpa penalti');
select is((select force_majeure from public.cancellations where booking_id=(select v::uuid from ctx where k='b7')), true, 'ditandai force majeure');

-- Mitra menolak wajib alasan
insert into ctx select 'b8', tests.new_booking(1, 17, 10)::text;
select throws_ok(format($q$select tests.call(%L, $x$select public.respond_booking(%L, false)$x$)$q$, tests.partner(1), (select v from ctx where k='b8')), 'reason_required', 'alasan tolak wajib');
select lives_ok(format($q$select tests.call(%L, $x$select public.respond_booking(%L, false, 'event')$x$)$q$, tests.partner(1), (select v from ctx where k='b8')), 'mitra menolak');
select is((select reject_reason::text from public.bookings where id=(select v::uuid from ctx where k='b8')), 'event', 'alasan tersimpan');

-- Kode unik tidak bentrok untuk total sama
insert into ctx select 'u1', tests.new_booking(1, 20, 10)::text;
insert into ctx select 'u2', tests.new_booking(1, 21, 10)::text;
select tests.accept((select v::uuid from ctx where k='u1'));
select tests.accept((select v::uuid from ctx where k='u2'));
select isnt((select unique_code from public.bookings where id=(select v::uuid from ctx where k='u1')),
            (select unique_code from public.bookings where id=(select v::uuid from ctx where k='u2')), 'kode unik berbeda');

select * from finish();
rollback;
