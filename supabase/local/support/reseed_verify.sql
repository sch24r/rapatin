-- Pemeriksaan sesudah reseed (scripts/reseed_remote.sh dan uji lokal). Setiap baris: pemeriksaan | ok.
select 'anon tak bisa eksekusi fungsi SECURITY DEFINER' as pemeriksaan,
  not exists (
    select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'public' and p.prosecdef and has_function_privilege('anon', p.oid, 'execute')) as ok
union all select 'realtime memuat tabel yang dipantau aplikasi',
  (select count(*) from pg_publication_tables
   where pubname = 'supabase_realtime' and schemaname = 'public'
     and tablename in ('renter_warnings', 'partner_penalties', 'payment_settings', 'qris_versions',
                       'recipient_corrections', 'payout_account_changes', 'profiles', 'admin_logs')) = 8
union all select '5 bucket Storage', (select count(*) from storage.buckets) = 5
union all select '16 policy storage.objects',
  (select count(*) from pg_policies where schemaname = 'storage' and tablename = 'objects') = 16
union all select 'RLS aktif di semua tabel public',
  not exists (select 1 from pg_tables where schemaname = 'public' and not rowsecurity)
union all select 'akun admin ada dan berperan admin',
  exists (select 1 from auth.users u join public.profiles p on p.id = u.id
          where u.email = 'admin@rapatin.id' and p.role = 'admin')
union all select 'UUID acak: tak ada ID tetap dari kode seed',
  not exists (select 1 from auth.users where id::text ~ '^[0-9a-f]{8}-0000-4000-8000-[0-9a-f]{12}$')
  and not exists (select 1 from public.bookings where id::text ~ '^[0-9a-f]{8}-0000-4000-8000-[0-9a-f]{12}$')
union all select 'payment_settings 1 baris', (select count(*) from public.payment_settings) = 1
order by 1;
