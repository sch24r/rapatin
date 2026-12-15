-- Job terjadwal, check-in, sengketa, reschedule (paritas InMemoryBackend.tick()).
select * from no_plan();
create temp table ctx (k text primary key, v text);
create function pg_temp.b(k text) returns uuid language sql as $$ select v::uuid from ctx where ctx.k = $1 $$;
create function pg_temp.st(k text) returns text language sql as $$ select status::text from public.bookings where id = pg_temp.b($1) $$;

-- Respons mitra kedaluwarsa
insert into ctx select 'p1', tests.new_booking(1, 10, 10)::text;
update public.bookings set response_deadline = now() - interval '1 minute' where id = pg_temp.b('p1');
select public.run_scheduled_jobs();
select is(pg_temp.st('p1'), 'expired', 'mitra diam → kedaluwarsa');
select is((select count(*)::int from public.notifications where type = 'booking_expired_no_response' and booking_id = pg_temp.b('p1')), 2, 'penyewa & mitra diberi tahu');

-- Batas bayar kedaluwarsa, slot terbuka lagi
insert into ctx select 'p2', tests.new_booking(1, 11, 10)::text;
select tests.accept(pg_temp.b('p2'));
update public.bookings set payment_deadline = now() - interval '1 minute' where id = pg_temp.b('p2');
select public.run_scheduled_jobs();
select is(pg_temp.st('p2'), 'expired', 'tidak bayar → kedaluwarsa');
select lives_ok($q$select tests.new_booking(1, 11, 10)$q$, 'slot dilepas setelah kedaluwarsa');

-- Pengingat bayar (sekali)
insert into ctx select 'p3', tests.new_booking(1, 12, 10)::text;
select tests.accept(pg_temp.b('p3'));
update public.bookings set payment_deadline = now() + interval '10 minutes' where id = pg_temp.b('p3');
select public.run_scheduled_jobs();
select public.run_scheduled_jobs();
select is((select count(*)::int from public.notifications where type = 'payment_reminder' and booking_id = pg_temp.b('p3')), 1, 'pengingat bayar sekali');

-- Check-in
insert into ctx select 'h1', tests.paid_booking(20, 10, 'h1')::text;
select throws_ok(format($q$select tests.call(%L, $x$select public.check_in_booking(%L)$x$)$q$, tests.partner(1), (select code from public.bookings where id = pg_temp.b('h1'))), 'too_early', 'check-in terlalu awal');
update public.bookings set starts_at = now() + interval '10 minutes', ends_at = now() + interval '130 minutes' where id = pg_temp.b('h1');
select throws_ok(format($q$select tests.call(%L, $x$select public.check_in_booking(%L)$x$)$q$, tests.partner(2), (select code from public.bookings where id = pg_temp.b('h1'))), 'forbidden', 'mitra lain tidak boleh check-in');
select lives_ok(format($q$select tests.call(%L, $x$select public.check_in_booking(%L)$x$)$q$, tests.partner(1), (select code from public.bookings where id = pg_temp.b('h1'))), 'check-in berhasil');
select throws_ok(format($q$select tests.call(%L, $x$select public.check_in_booking(%L)$x$)$q$, tests.partner(1), (select code from public.bookings where id = pg_temp.b('h1'))), 'already_checked_in', 'check-in dua kali ditolak');

-- Sengketa di luar jendela (acara belum mulai)
select throws_ok(format($q$select tests.call(%L, $x$select public.open_dispute(%L, 'Proyektor mati total', array['dispute-evidence/a.jpg'])$x$)$q$, tests.renter(1), (select v from ctx where k='h1')), 'dispute_window', 'laporan sebelum acara mulai ditolak');

-- Acara berjalan → laporan penyewa menahan payout
update public.bookings set starts_at = now() - interval '20 minutes', ends_at = now() + interval '100 minutes' where id = pg_temp.b('h1');
select throws_ok(format($q$select tests.call(%L, $x$select public.open_dispute(%L, 'Proyektor mati total', array[]::text[])$x$)$q$, tests.renter(1), (select v from ctx where k='h1')), 'evidence_required', 'foto bukti wajib');
select throws_ok(format($q$select tests.call(%L, $x$select public.open_dispute(%L, 'pendek', array['a.jpg'])$x$)$q$, tests.renter(1), (select v from ctx where k='h1')), 'description_required', 'deskripsi wajib');
select throws_ok(format($q$select tests.call(%L, $x$select public.open_dispute(%L, 'Proyektor mati total', array['a.jpg'])$x$)$q$, tests.renter(2), (select v from ctx where k='h1')), 'forbidden', 'penyewa lain tidak boleh melapor');
insert into ctx select 'd1', tests.as_user(tests.renter(1), format($q$select (public.open_dispute(%L, 'Proyektor mati total sejak awal', array['dispute-evidence/a.jpg'])).id$q$, (select v from ctx where k='h1')));
select is((select held_by_dispute from public.payouts where booking_id = pg_temp.b('h1')), true, 'payout ditahan');
select throws_ok(format($q$select tests.call(%L, $x$select public.open_dispute(%L, 'Proyektor mati total sejak awal', array['b.jpg'])$x$)$q$, tests.renter(1), (select v from ctx where k='h1')), 'dispute_exists', '1 laporan per pelapor');
select lives_ok(format($q$select tests.call(%L, $x$select public.respond_dispute(%L, 'Sudah kami ganti proyektornya', array[]::text[])$x$)$q$, tests.partner(1), (select v from ctx where k='d1')), 'mitra menanggapi');
select is(tests.as_user(tests.partner(1), format('select count(*) from public.disputes where id = %L', (select v from ctx where k='d1')))::int, 1, 'mitra melihat laporan penyewa');
select throws_ok(format($q$select tests.call(%L, $x$select public.resolve_dispute(%L, 'release')$x$)$q$, tests.partner(1), (select v from ctx where k='d1')), 'forbidden', 'mitra tidak boleh memutuskan');
select throws_ok(format($q$select tests.call(%L, $x$select public.resolve_dispute(%L, 'warning')$x$)$q$, tests.admin(), (select v from ctx where k='d1')), 'invalid_outcome', 'keputusan harus sesuai jenis laporan');
select throws_ok(format($q$select tests.call(%L, $x$select public.resolve_dispute(%L, 'partial_refund', 99999999)$x$)$q$, tests.admin(), (select v from ctx where k='d1')), 'invalid_amount', 'refund sebagian ≤ bersih mitra');
-- payout tetap ditahan walau lewat waktunya
update public.payouts set ready_at = now() - interval '1 hour' where booking_id = pg_temp.b('h1');
update public.bookings set status = 'completed', starts_at = now() - interval '4 hours', ends_at = now() - interval '2 hours' where id = pg_temp.b('h1');
select public.run_scheduled_jobs();
select is((select status::text from public.payouts where booking_id = pg_temp.b('h1')), 'held', 'sengketa terbuka menahan payout');
select lives_ok(format($q$select tests.call(%L, $x$select public.resolve_dispute(%L, 'partial_refund', 100000)$x$)$q$, tests.admin(), (select v from ctx where k='d1')), 'admin putuskan refund sebagian');
select is((select net from public.payouts where booking_id = pg_temp.b('h1')),
  (select room_fee + min_order_total - discount - 20000 - 100000 from public.bookings where id = pg_temp.b('h1')), 'payout dikurangi refund sebagian');
select is((select refund_amount from public.cancellations where booking_id = pg_temp.b('h1')), 100000, 'refund sebagian ke penyewa');
select is((select count(*)::int from public.partner_penalties where booking_id = pg_temp.b('h1')), 1, 'penalti sengketa terbukti');
select public.run_scheduled_jobs();
select is((select status::text from public.payouts where booking_id = pg_temp.b('h1')), 'ready', 'setelah putusan payout siap');
select throws_ok(format($q$select tests.call(%L, $x$select public.mark_payouts_paid(array[%L]::uuid[], 'x', 'BCA', 'PT')$x$)$q$, tests.admin(), (select id from public.payouts where booking_id = pg_temp.b('h1'))), 'reference_required', 'referensi transfer wajib');
select lives_ok(format($q$select tests.call(%L, $x$select public.mark_payouts_paid(array[%L]::uuid[], 'TRF-9001', 'BCA', 'PT Rapatin Digital')$x$)$q$, tests.admin(), (select id from public.payouts where booking_id = pg_temp.b('h1'))), 'admin mencairkan');
select is((select sent_from_account_name from public.payouts where booking_id = pg_temp.b('h1')), 'PT Rapatin Digital', 'nama rekening pengirim tercatat');

-- Laporan mitra hanya dicatat
insert into ctx select 'h2', tests.paid_booking(21, 10, 'h2')::text;
update public.bookings set starts_at = now() - interval '20 minutes', ends_at = now() + interval '100 minutes' where id = pg_temp.b('h2');
insert into ctx select 'd2', tests.as_user(tests.partner(1), format($q$select (public.open_dispute(%L, 'Tamu merusak kursi ruangan', array['dispute-evidence/k.jpg'])).id$q$, (select v from ctx where k='h2')));
select is((select held_by_dispute from public.payouts where booking_id = pg_temp.b('h2')), false, 'laporan mitra tidak menahan dana');
select throws_ok(format($q$select tests.call(%L, $x$select public.resolve_dispute(%L, 'warning')$x$)$q$, tests.admin(), (select v from ctx where k='d2')), 'await_response', 'admin menunggu tanggapan penyewa');
select lives_ok(format($q$select tests.call(%L, $x$select public.respond_dispute(%L, 'Itu bukan ulah kami', array[]::text[])$x$)$q$, tests.renter(1), (select v from ctx where k='d2')), 'penyewa menanggapi laporan mitra');
select throws_ok(format($q$select tests.call(%L, $x$select public.resolve_dispute(%L, 'full_refund')$x$)$q$, tests.admin(), (select v from ctx where k='d2')), 'invalid_outcome', 'laporan mitra tak bisa refund');
select lives_ok(format($q$select tests.call(%L, $x$select public.resolve_dispute(%L, 'warning')$x$)$q$, tests.admin(), (select v from ctx where k='d2')), 'admin memberi peringatan');

update public.bookings set status = 'completed' where id = pg_temp.b('h2'); -- bebaskan ruang untuk skenario berikut

-- No-show & selesai & payout siap
insert into ctx select 'n1', tests.paid_booking(22, 10, 'n1')::text;
update public.bookings set starts_at = now() - interval '31 minutes', ends_at = now() + interval '89 minutes' where id = pg_temp.b('n1');
select public.run_scheduled_jobs();
select is(pg_temp.st('n1'), 'no_show', 'tanpa check-in 30 menit → no_show');
update public.payouts set ready_at = now() - interval '1 minute' where booking_id = pg_temp.b('n1');
select public.run_scheduled_jobs();
select is((select status::text from public.payouts where booking_id = pg_temp.b('n1')), 'ready', 'payout no-show siap');

insert into ctx select 'c1', tests.paid_booking(23, 10, 'c1')::text;
update public.bookings set starts_at = now() - interval '130 minutes', ends_at = now() - interval '10 minutes', checked_in_at = now() - interval '120 minutes' where id = pg_temp.b('c1');
select public.run_scheduled_jobs();
select is(pg_temp.st('c1'), 'completed', 'check-in + acara berakhir → completed');
select is((select count(*)::int from public.notifications where type = 'rating_request' and booking_id = pg_temp.b('c1')), 1, 'minta rating');
select public.run_scheduled_jobs();
select is((select count(*)::int from public.notifications where type = 'rating_request' and booking_id = pg_temp.b('c1')), 1, 'job idempoten');

-- Pengingat acara (sekali)
insert into ctx select 'r1', tests.paid_booking(24, 10, 'r1')::text;
update public.bookings set starts_at = now() + interval '90 minutes', ends_at = now() + interval '210 minutes' where id = pg_temp.b('r1');
select public.run_scheduled_jobs();
select public.run_scheduled_jobs();
select is((select count(*)::int from public.notifications where type = 'event_reminder_partner' and booking_id = pg_temp.b('r1')), 1, 'pengingat 2 jam ke mitra sekali');
select is((select count(*)::int from public.notifications where type = 'event_reminder_renter' and booking_id = pg_temp.b('r1')), 1, 'pengingat H-1 ke penyewa sekali');

-- Reschedule
insert into ctx select 'rs', tests.paid_booking(25, 10, 'rs')::text;
select throws_ok(format($q$select tests.call(%L, $x$select public.request_reschedule(%L, tests.at(25, 9))$x$)$q$, tests.renter(1), (select v from ctx where k='rs')), 'outside_hours', 'jadwal baru di luar jam buka');
select lives_ok(format($q$select tests.call(%L, $x$select public.request_reschedule(%L, tests.at(25, 14))$x$)$q$, tests.renter(1), (select v from ctx where k='rs')), 'permintaan ubah jadwal');
select throws_ok(format($q$select tests.call(%L, $x$select public.request_reschedule(%L, tests.at(25, 16))$x$)$q$, tests.renter(1), (select v from ctx where k='rs')), 'reschedule_pending', 'hanya satu permintaan menunggu');
select throws_ok(format($q$select tests.call(%L, $x$select public.respond_reschedule(%L, true)$x$)$q$, tests.partner(2), (select id from public.reschedule_requests where booking_id = pg_temp.b('rs'))), 'forbidden', 'mitra lain tidak boleh menyetujui');
select lives_ok(format($q$select tests.call(%L, $x$select public.respond_reschedule(%L, true)$x$)$q$, tests.partner(1), (select id from public.reschedule_requests where booking_id = pg_temp.b('rs'))), 'mitra menyetujui');
select is((select starts_at from public.bookings where id = pg_temp.b('rs')), tests.at(25, 14), 'jadwal pindah');
select is((select cancel_deadline from public.bookings where id = pg_temp.b('rs')), tests.at(25, 14) - interval '24 hours', 'batas batal ikut jadwal baru');
select throws_ok(format($q$select tests.call(%L, $x$select public.request_reschedule(%L, tests.at(25, 17))$x$)$q$, tests.renter(1), (select v from ctx where k='rs')), 'reschedule_limit', 'maks 1× reschedule');

-- Reschedule: mitra diam → lapsed, kuota tidak terpakai
insert into ctx select 'rs2', tests.paid_booking(26, 10, 'rs2')::text;
select lives_ok(format($q$select tests.call(%L, $x$select public.request_reschedule(%L, tests.at(26, 14))$x$)$q$, tests.renter(1), (select v from ctx where k='rs2')), 'permintaan kedua booking');
update public.reschedule_requests set response_deadline = now() - interval '1 minute' where booking_id = pg_temp.b('rs2');
select public.run_scheduled_jobs();
select is((select status::text from public.reschedule_requests where booking_id = pg_temp.b('rs2')), 'lapsed', 'lapsed saat mitra diam');
select is((select reschedule_count from public.bookings where id = pg_temp.b('rs2')), 0, 'kuota tidak terpakai');

select * from finish();
rollback;
