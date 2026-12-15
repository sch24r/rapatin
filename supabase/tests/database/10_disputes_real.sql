-- Sengketa: tenggat respons mitra, gerbang keputusan admin, notifikasi admin, refund minta rekening.
select * from no_plan();
create temp table ctx (k text primary key, v text);
create function pg_temp.b(k text) returns uuid language sql as $$ select v::uuid from ctx where ctx.k = $1 $$;

insert into ctx select 'h', tests.paid_booking(22, 10, 'dr')::text;
update public.bookings set status = 'completed', starts_at = now() - interval '4 hours', ends_at = now() - interval '2 hours', checked_in_at = now() - interval '4 hours' where id = pg_temp.b('h');
insert into ctx select 'd', tests.as_user(tests.renter(1), format($q$select (public.open_dispute(%L, 'Proyektor mati total sejak awal', array['dispute-evidence/z.jpg'])).id$q$, (select v from ctx where k='h')));
select is((select respond_by > now() + interval '23 hours' from public.disputes where id = pg_temp.b('d')), true, 'tenggat respons mitra 24 jam');
select is((select count(*)::int from public.notifications n join public.profiles p on p.id = n.recipient_id where p.role = 'admin' and n.type = 'dispute_opened' and n.booking_id = pg_temp.b('h')), 1, 'admin diberi tahu sengketa baru');
select throws_ok(format($q$select tests.call(%L, $x$select public.resolve_dispute(%L, 'release')$x$)$q$, tests.admin(), (select v from ctx where k='d')), 'await_response', 'admin menunggu tanggapan mitra');

-- Mitra lewat tenggat → ditandai, admin boleh memutuskan
update public.disputes set respond_by = now() - interval '1 minute' where id = pg_temp.b('d');
select public.run_scheduled_jobs();
select public.run_scheduled_jobs();
select is((select respond_overdue from public.disputes where id = pg_temp.b('d')), true, 'ditandai mitra tidak menanggapi');
select is((select count(*)::int from public.notifications where type = 'dispute_overdue' and booking_id = pg_temp.b('h')), 1, 'admin diberi tahu terlambat (sekali)');
select throws_ok(format($q$select tests.call(%L, $x$select public.respond_dispute(%L, 'Terlambat menjawab', array[]::text[])$x$)$q$, tests.partner(1), (select v from ctx where k='d')), 'respond_overdue', 'tanggapan setelah tenggat ditolak');
select lives_ok(format($q$select tests.call(%L, $x$select public.resolve_dispute(%L, 'full_refund')$x$)$q$, tests.admin(), (select v from ctx where k='d')), 'admin putuskan setelah tenggat');
select is((select refund_amount from public.cancellations where booking_id = pg_temp.b('h')), (select paid_amount from public.bookings where id = pg_temp.b('h')), 'refund penuh = uang masuk');
select is((select count(*)::int from public.notifications where type = 'refund_account_needed' and booking_id = pg_temp.b('h')), 1, 'penyewa diminta isi rekening refund');
select throws_ok(format($q$select tests.call(%L, $x$select public.complete_refund(%L, 'TRF-1', 'BCA', 'PT')$x$)$q$, tests.admin(), (select id from public.cancellations where booking_id = pg_temp.b('h'))), 'refund_account_required', 'refund tak bisa selesai tanpa rekening');
select lives_ok(format($q$select tests.call(%L, $x$select public.submit_refund_account(%L, 'BCA', '1234567890', 'Penyewa Satu')$x$)$q$, tests.renter(1), (select v from ctx where k='h')), 'penyewa isi rekening refund');
select lives_ok(format($q$select tests.call(%L, $x$select public.complete_refund(%L, 'TRF-7001', 'BCA', 'PT Rapatin Digital')$x$)$q$, tests.admin(), (select id from public.cancellations where booking_id = pg_temp.b('h'))), 'admin transfer refund sengketa');
select throws_ok(format($q$select tests.call(%L, $x$select public.resolve_dispute(%L, 'release')$x$)$q$, tests.admin(), (select v from ctx where k='d')), 'already_processed', 'keputusan final');

-- Mitra menanggapi tepat waktu: sekali saja, admin diberi tahu
insert into ctx select 'h2', tests.paid_booking(23, 10, 'dr2')::text;
update public.bookings set status = 'completed', starts_at = now() - interval '4 hours', ends_at = now() - interval '2 hours', checked_in_at = now() - interval '4 hours' where id = pg_temp.b('h2');
insert into ctx select 'd2', tests.as_user(tests.renter(1), format($q$select (public.open_dispute(%L, 'Ruangan kotor sekali saat tiba', array['dispute-evidence/y.jpg'])).id$q$, (select v from ctx where k='h2')));
select lives_ok(format($q$select tests.call(%L, $x$select public.respond_dispute(%L, 'Kami sudah bersihkan', array[]::text[])$x$)$q$, tests.partner(1), (select v from ctx where k='d2')), 'mitra menanggapi tepat waktu');
select throws_ok(format($q$select tests.call(%L, $x$select public.respond_dispute(%L, 'Tanggapan kedua', array[]::text[])$x$)$q$, tests.partner(1), (select v from ctx where k='d2')), 'already_responded', 'tanggapan hanya sekali');
select is((select count(*)::int from public.notifications where type = 'dispute_responded' and booking_id = pg_temp.b('h2')), 1, 'admin diberi tahu mitra menanggapi');
select lives_ok(format($q$select tests.call(%L, $x$select public.resolve_dispute(%L, 'release')$x$)$q$, tests.admin(), (select v from ctx where k='d2')), 'admin putuskan setelah ditanggapi');
select * from finish();
