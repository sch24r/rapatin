-- Laporan mitra → penyewa menanggapi → ganti rugi, peringatan, blokir.
select * from no_plan();
create temp table ctx (k text primary key, v text);
create function pg_temp.b(k text) returns uuid language sql as $$ select v::uuid from ctx where ctx.k = $1 $$;

insert into ctx select 'h', tests.paid_booking(24, 10, 'rr')::text;
update public.bookings set status = 'completed', starts_at = now() - interval '4 hours', ends_at = now() - interval '2 hours', checked_in_at = now() - interval '4 hours' where id = pg_temp.b('h');
select throws_ok(format($q$select tests.call(%L, $x$select public.open_dispute(%L, 'Tamu merusak kursi', array['dispute-evidence/k.jpg'], 99999999)$x$)$q$, tests.partner(1), (select v from ctx where k='h')), 'invalid_amount', 'ganti rugi diminta terlalu besar');
insert into ctx select 'd', tests.as_user(tests.partner(1), format($q$select (public.open_dispute(%L, 'Tamu merusak kursi ruangan', array['dispute-evidence/k.jpg'], 300000)).id$q$, (select v from ctx where k='h')));
select is((select count(*)::int from public.notifications where type = 'dispute_opened' and recipient_id = tests.renter(1) and booking_id = pg_temp.b('h')), 1, 'penyewa diberi tahu laporan mitra');
select is(tests.as_user(tests.renter(1), format('select count(*) from public.disputes where id = %L', (select v from ctx where k='d')))::int, 1, 'penyewa melihat laporan mitra');
select is(tests.as_user(tests.renter(2), format('select count(*) from public.disputes where id = %L', (select v from ctx where k='d')))::int, 0, 'penyewa lain tak melihat');
select throws_ok(format($q$select tests.call(%L, $x$select public.respond_dispute(%L, 'Bukan saya pelakunya', array[]::text[])$x$)$q$, tests.renter(2), (select v from ctx where k='d')), 'forbidden', 'hanya penyewa booking yang boleh menanggapi');
select throws_ok(format($q$select tests.call(%L, $x$select public.resolve_dispute(%L, 'damages', null, null, 100000)$x$)$q$, tests.admin(), (select v from ctx where k='d')), 'await_response', 'admin menunggu penyewa');
select lives_ok(format($q$select tests.call(%L, $x$select public.respond_dispute(%L, 'Kursi sudah rusak sebelumnya', array[]::text[])$x$)$q$, tests.renter(1), (select v from ctx where k='d')), 'penyewa menanggapi');
select throws_ok(format($q$select tests.call(%L, $x$select public.respond_dispute(%L, 'Tanggapan kedua', array[]::text[])$x$)$q$, tests.renter(1), (select v from ctx where k='d')), 'already_responded', 'tanggapan hanya sekali');
select throws_ok(format($q$select tests.call(%L, $x$select public.resolve_dispute(%L, 'damages', null, null, 400000)$x$)$q$, tests.admin(), (select v from ctx where k='d')), 'invalid_amount', 'ganti rugi ≤ permintaan mitra');
select lives_ok(format($q$select tests.call(%L, $x$select public.resolve_dispute(%L, 'damages', null, 'Terbukti', 200000)$x$)$q$, tests.admin(), (select v from ctx where k='d')), 'admin putuskan ganti rugi 200.000');
select is((select count(*)::int from public.renter_warnings where renter_id = tests.renter(1) and dispute_id = pg_temp.b('d')), 1, 'peringatan penyewa tercatat');
select is((select damages_due_at > now() + interval '2 days 23 hours' from public.disputes where id = pg_temp.b('d')), true, 'tenggat bayar 3 hari');

-- Bayar bertahap + verifikasi + teruskan ke mitra
insert into ctx select 'p1', tests.as_user(tests.renter(1), format($q$select (public.submit_damages_proof(%L, 'payment-proofs/dm1.jpg', 'hash-dm1', 'BCA', 'Penyewa Satu')).id$q$, (select v from ctx where k='d')));
select throws_ok(format($q$select tests.call(%L, $x$select public.submit_damages_proof(%L, 'payment-proofs/dm2.jpg', 'hash-dm2', 'BCA', 'Penyewa Satu')$x$)$q$, tests.renter(1), (select v from ctx where k='d')), 'already_processed', 'satu bukti menunggu per sengketa');
select throws_ok(format($q$select tests.call(%L, $x$select public.verify_damages_payment(%L, true, null, 999999)$x$)$q$, tests.admin(), (select v from ctx where k='p1')), 'invalid_amount', 'nominal ≤ sisa');
select lives_ok(format($q$select tests.call(%L, $x$select public.verify_damages_payment(%L, true, null, 150000)$x$)$q$, tests.admin(), (select v from ctx where k='p1')), 'admin terima 150.000');
select is((select damages_paid from public.disputes where id = pg_temp.b('d')), 150000, 'terbayar sebagian');
select throws_ok(format($q$select tests.call(%L, $x$select public.forward_damages(%L, 'TRF-5001')$x$)$q$, tests.admin(), (select v from ctx where k='d')), 'invalid_status', 'belum lunas, belum bisa diteruskan');
insert into ctx select 'p2', tests.as_user(tests.renter(1), format($q$select (public.submit_damages_proof(%L, 'payment-proofs/dm3.jpg', 'hash-dm3', 'BCA', 'Penyewa Satu')).id$q$, (select v from ctx where k='d')));
select lives_ok(format($q$select tests.call(%L, $x$select public.verify_damages_payment(%L, true, null, 50000)$x$)$q$, tests.admin(), (select v from ctx where k='p2')), 'admin terima sisa 50.000');
select lives_ok(format($q$select tests.call(%L, $x$select public.forward_damages(%L, 'TRF-5001')$x$)$q$, tests.admin(), (select v from ctx where k='d')), 'diteruskan ke mitra');
select is((select count(*)::int from public.notifications where type = 'damage_claim' and recipient_id = tests.partner(1) and booking_id = pg_temp.b('h')), 1, 'mitra diberi tahu');

-- Tunggakan: peringatan tambahan + blokir; admin membebaskan
insert into ctx select 'h2', tests.paid_booking(25, 10, 'rr2')::text;
update public.bookings set status = 'completed', starts_at = now() - interval '4 hours', ends_at = now() - interval '2 hours', checked_in_at = now() - interval '4 hours' where id = pg_temp.b('h2');
insert into ctx select 'd2', tests.as_user(tests.partner(1), format($q$select (public.open_dispute(%L, 'Dinding dicoret-coret tamu', array['dispute-evidence/w.jpg'], 100000)).id$q$, (select v from ctx where k='h2')));
update public.disputes set respond_by = now() - interval '1 minute' where id = pg_temp.b('d2');
select lives_ok(format($q$select tests.call(%L, $x$select public.resolve_dispute(%L, 'damages', null, 'Ya', 100000)$x$)$q$, tests.admin(), (select v from ctx where k='d2')), 'admin putuskan setelah tenggat penyewa');
select lives_ok($q$select tests.new_booking(1, 14, 10)$q$, 'belum menunggak: masih bisa booking');
update public.disputes set damages_due_at = now() - interval '1 minute' where id = pg_temp.b('d2');
select public.run_scheduled_jobs();
select public.run_scheduled_jobs();
select is((select count(*)::int from public.renter_warnings where dispute_id = pg_temp.b('d2') and reason = 'damages_unpaid'), 1, 'peringatan tunggakan sekali');
select throws_ok($q$select tests.new_booking(1, 15, 10)$q$, 'renter_blocked', 'penyewa diblokir booking baru');
select lives_ok(format($q$select tests.call(%L, $x$select public.waive_damages(%L, 'Kasus damai')$x$)$q$, tests.admin(), (select v from ctx where k='d2')), 'admin membebaskan');
select lives_ok($q$select tests.new_booking(1, 15, 10)$q$, 'bebas → bisa booking lagi');
select * from finish();
