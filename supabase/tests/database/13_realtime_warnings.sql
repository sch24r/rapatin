-- Tabel peringatan/penalti terpublikasi ke Realtime.
begin;
select plan(2);
select ok(exists (select 1 from pg_publication_tables where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'renter_warnings'), 'renter_warnings terpublikasi');
select ok(exists (select 1 from pg_publication_tables where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'partner_penalties'), 'partner_penalties terpublikasi');
select * from finish();
rollback;
