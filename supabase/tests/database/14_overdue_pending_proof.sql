-- Penyewa yang sudah mengunggah bukti ganti rugi tidak ditandai menunggak
-- selama bukti masih menunggu verifikasi admin.
begin;
select plan(8);
create temp table ctx (k text primary key, v text);
create function pg_temp.b(k text) returns uuid language sql as $$ select v::uuid from ctx where ctx.k = $1 $$;

insert into ctx select 'h', tests.paid_booking(26, 10, 'pp')::text;
update public.bookings set status = 'completed', starts_at = now() - interval '4 hours', ends_at = now() - interval '2 hours', checked_in_at = now() - interval '4 hours' where id = pg_temp.b('h');
insert into ctx select 'd', tests.as_user(tests.partner(1), format($q$select (public.open_dispute(%L, 'Meja patah', array['dispute-evidence/m.jpg'], 100000)).id$q$, (select v from ctx where k='h')));
update public.disputes set respond_by = now() - interval '1 minute' where id = pg_temp.b('d');
select lives_ok(format($q$select tests.call(%L, $x$select public.resolve_dispute(%L, 'damages', null, 'Ya', 100000)$x$)$q$, tests.admin(), (select v from ctx where k='d')), 'admin putuskan ganti rugi');

insert into ctx select 'p', tests.as_user(tests.renter(1), format($q$select (public.submit_damages_proof(%L, 'payment-proofs/pp1.jpg', 'hash-pp1', 'BCA', 'Penyewa Satu')).id$q$, (select v from ctx where k='d')));
update public.disputes set damages_due_at = now() - interval '1 minute' where id = pg_temp.b('d');
select public.run_scheduled_jobs();
select is((select count(*)::int from public.renter_warnings where dispute_id = pg_temp.b('d') and reason = 'damages_unpaid'), 0, 'bukti menunggu verifikasi: tidak ada peringatan tunggakan');
select is((select damages_overdue_at is null from public.disputes where id = pg_temp.b('d')), true, 'bukti menunggu verifikasi: belum ditandai menunggak');
select lives_ok($q$select tests.new_booking(1, 16, 10)$q$, 'bukti menunggu verifikasi: tetap bisa booking');

select lives_ok(format($q$select tests.call(%L, $x$select public.verify_damages_payment(%L, false, 'Nominal tidak cocok', null)$x$)$q$, tests.admin(), (select v from ctx where k='p')), 'admin menolak bukti');
select public.run_scheduled_jobs();
select is((select count(*)::int from public.renter_warnings where dispute_id = pg_temp.b('d') and reason = 'damages_unpaid'), 1, 'bukti ditolak dan lewat tenggat: peringatan tunggakan');
select public.run_scheduled_jobs();
select is((select count(*)::int from public.renter_warnings where dispute_id = pg_temp.b('d') and reason = 'damages_unpaid'), 1, 'peringatan tunggakan tidak berulang');
select throws_ok($q$select tests.new_booking(1, 17, 10)$q$, 'renter_blocked', 'bukti ditolak dan lewat tenggat: penyewa diblokir');

select * from finish();
rollback;
