-- anon tidak boleh mengeksekusi fungsi SECURITY DEFINER apa pun di schema public.
begin;
select plan(1);

select is(
  (select coalesce(string_agg(p.proname, ', ' order by p.proname), '')
     from pg_proc p join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'public' and p.prosecdef
      and has_function_privilege('anon', p.oid, 'execute')),
  '',
  'tidak ada fungsi security definer yang bisa dipanggil anon'
);

select * from finish();
rollback;
