-- Pembayaran bertahap: admin menetapkan nominal; kurang -> partially_paid, QRIS sisa, lunas.
select * from no_plan();
create temp table ctx (k text primary key, v text);
grant all on ctx to public;

-- Booking baru: penyewa tak mengisi nominal.
insert into ctx select 'pb', tests.new_booking(1, 50, 10)::text;
select tests.accept((select v::uuid from ctx where k='pb'));
insert into ctx select 'pp1', tests.pay((select v::uuid from ctx where k='pb'), 'cicil-1')::text;
select is((select transferred_amount from public.payments where id = (select v::uuid from ctx where k='pp1')), null, 'nominal transfer tak diisi penyewa');

-- Nominal wajib & tak boleh melebihi sisa.
select throws_ok(format($q$select tests.call(%L, $x$select public.verify_payment(%L, true, null, null)$x$)$q$, tests.admin(), (select v from ctx where k='pp1')),
  'amount_required', 'nominal wajib diisi admin');
select throws_ok(format($q$select tests.call(%L, $x$select public.verify_payment(%L, true, null, 999999999)$x$)$q$, tests.admin(), (select v from ctx where k='pp1')),
  'invalid_amount', 'nominal melebihi sisa ditolak');

-- Terima sebagian: 40.000.
select tests.verify((select v::uuid from ctx where k='pp1'), true, 40000);
select is((select status::text from public.bookings where id = (select v::uuid from ctx where k='pb')), 'partially_paid', 'sebagian → partially_paid');
select is((select paid_amount from public.bookings where id = (select v::uuid from ctx where k='pb')), 40000, 'paid_amount = 40.000');
select is((select count(*)::int from public.payouts where booking_id = (select v::uuid from ctx where k='pb')), 0, 'payout belum dibuat');
select is((select topup_amount from public.bookings where id = (select v::uuid from ctx where k='pb')), null, 'QRIS sisa belum diterbitkan');
select throws_ok(format($q$select tests.pay(%L, 'cicil-x')$q$, (select v from ctx where k='pb')), 'invalid_status', 'belum boleh unggah sebelum QRIS sisa terbit');

-- Hanya admin menerbitkan QRIS sisa.
select throws_ok(format($q$select tests.call(%L, $x$select public.issue_topup_qris(%L)$x$)$q$, tests.renter(1), (select v from ctx where k='pb')), 'forbidden', 'penyewa tak boleh menerbitkan QRIS sisa');
select is((select tests.as_user(tests.admin(), format($q$select (public.issue_topup_qris(%L)).topup_amount$q$, (select v from ctx where k='pb'))))::int,
  (select total_amount - 40000 from public.bookings where id = (select v::uuid from ctx where k='pb')), 'QRIS sisa = total − masuk');

-- Admin salah nominal → koreksi.
select is((select tests.as_user(tests.admin(), format($q$select (public.correct_payment_amount(%L, 30000)).paid_amount$q$, (select v from ctx where k='pp1'))))::int, 30000, 'nominal dikoreksi');

-- Pelunasan: unggah lagi; sisa penuh → paid + payout.
select tests.as_user(tests.admin(), format($q$select (public.issue_topup_qris(%L)).id$q$, (select v from ctx where k='pb')));
insert into ctx select 'pp2', tests.pay((select v::uuid from ctx where k='pb'), 'cicil-2')::text;
select is((select status::text from public.bookings where id = (select v::uuid from ctx where k='pb')), 'awaiting_verification', 'bukti pelunasan → menunggu verifikasi');
select tests.verify((select v::uuid from ctx where k='pp2'));
select is((select status::text from public.bookings where id = (select v::uuid from ctx where k='pb')), 'paid', 'sisa lunas → paid');
select is((select paid_amount from public.bookings where id = (select v::uuid from ctx where k='pb')), (select total_amount from public.bookings where id = (select v::uuid from ctx where k='pb')), 'paid_amount = total');
select is((select count(*)::int from public.payouts where booking_id = (select v::uuid from ctx where k='pb')), 1, 'payout dibuat saat lunas penuh');

-- Batal saat sebagian: refund = masuk − biaya layanan.
insert into ctx select 'pc', tests.new_booking(1, 51, 10)::text;
select tests.accept((select v::uuid from ctx where k='pc'));
select tests.verify(tests.pay((select v::uuid from ctx where k='pc'), 'cicil-3'), true, 50000);
select tests.as_user(tests.renter(1), format($q$select (public.cancel_booking(%L, 'ubah rencana', 'BCA', '1234567890', 'Alden Pratama')).id$q$, (select v from ctx where k='pc')));
select is((select refund_amount from public.cancellations where booking_id = (select v::uuid from ctx where k='pc')), 50000 - 3000, 'refund sebagian = masuk − biaya layanan');
select is((select status::text from public.bookings where id = (select v::uuid from ctx where k='pc')), 'cancelled', 'booking batal');

-- Pembayaran sebagian yang lewat batas dibatalkan otomatis + refund.
insert into ctx select 'pd', tests.new_booking(1, 52, 10)::text;
select tests.accept((select v::uuid from ctx where k='pd'));
select tests.verify(tests.pay((select v::uuid from ctx where k='pd'), 'cicil-4'), true, 20000);
update public.bookings set payment_deadline = now() - interval '1 minute' where id = (select v::uuid from ctx where k='pd');
select public.run_scheduled_jobs();
select is((select status::text from public.bookings where id = (select v::uuid from ctx where k='pd')), 'cancelled', 'lewat batas pelunasan → dibatalkan');
select is((select refund_amount from public.cancellations where booking_id = (select v::uuid from ctx where k='pd')), 17000, 'refund otomatis 20.000 − 3.000');
select is((select status::text from public.cancellations where booking_id = (select v::uuid from ctx where k='pd')), 'processing', 'refund menunggu rekening & transfer admin');

-- Fee mitra tak melebihi gross (net ≥ 0) pada booking kecil.
select ok(not has_function_privilege('authenticated', 'public._finalize_payment(uuid)', 'execute'), '_finalize_payment tak terbuka');
select * from finish();
