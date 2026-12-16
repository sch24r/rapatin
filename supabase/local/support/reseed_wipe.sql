-- Mengosongkan proyek (dipakai scripts/reseed_remote.sh; diuji lokal di docker).
-- Urutan penting:
--  1. jadwal cron dilepas (fungsinya akan hilang),
--  2. auth.users dikosongkan (cascade ke profil, identitas, sesi),
--  3. skema public dibuang lalu dibuat ulang,
--  4. policy di storage.objects DIBUANG: ia ada di skema storage, jadi tidak ikut
--     `drop schema public`; tanpa ini migrasi 07/…/renter_reports gagal "already exists",
--  5. riwayat migrasi dihapus agar `db reset` menerapkan ulang semuanya.
-- Berkas di Storage TIDAK dihapus di sini: tabel storage dilindungi trigger
-- (hapus lewat Storage API; skrip memanggil `supabase storage rm`).
do $$
begin
  if to_regclass('cron.job') is not null then
    perform cron.unschedule(jobid) from cron.job where jobname = 'rapatin-scheduled-jobs';
  end if;
end $$;

drop schema if exists private cascade;
truncate table auth.users cascade;

-- Sisa jejak lama yang tidak terikat FK ke auth.users. Bila peran tak punya hak,
-- dilewati (bukan kegagalan reseed).
do $$
begin
  begin
    truncate table auth.audit_log_entries;
  exception when others then
    raise notice 'audit_log_entries dilewati: %', sqlerrm;
  end;
  begin
    if to_regclass('cron.job_run_details') is not null then
      truncate table cron.job_run_details;
    end if;
  exception when others then
    raise notice 'cron.job_run_details dilewati: %', sqlerrm;
  end;
end $$;

drop schema if exists public cascade;
create schema public;
grant usage on schema public to postgres, anon, authenticated, service_role;
alter default privileges in schema public grant all on tables to postgres, anon, authenticated, service_role;
alter default privileges in schema public grant all on functions to postgres, anon, authenticated, service_role;
alter default privileges in schema public grant all on sequences to postgres, anon, authenticated, service_role;

do $$
declare p record;
begin
  for p in select policyname from pg_policies where schemaname = 'storage' and tablename = 'objects' loop
    execute format('drop policy %I on storage.objects', p.policyname);
  end loop;
  if to_regclass('supabase_migrations.schema_migrations') is not null then
    delete from supabase_migrations.schema_migrations where true;
  end if;
end $$;
