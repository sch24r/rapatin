-- Konfigurasi: kata sandi dari `select set_config('seed.admin_pw', ..., false)`
-- yang dijalankan sebelum berkas ini (scripts/reseed_remote.sh). Tanpa itu,
-- dipakai 'rapatin-demo' (hanya untuk lokal/CI).
create temp table seed_cfg as select
  coalesce(nullif(current_setting('seed.admin_pw', true), ''), 'rapatin-demo') as admin_pw,
  coalesce(nullif(current_setting('seed.demo_pw', true), ''), 'rapatin-demo') as demo_pw;
create temp table seed_ids (old text primary key, new text not null);
create temp table seed_anchor as select
  now() as n, (date_trunc('day', now() at time zone 'Asia/Jakarta') at time zone 'Asia/Jakarta') as d;

do $seedrun$
declare
  body text := $seed$
-- =====================================================
-- DIBANGKITKAN oleh `flutter test tool/gen_seed.dart`. Jangan diedit.
-- Seed minimal (produksi): hanya akun admin.
-- Kata sandi: seed.admin_pw (wajib diisi oleh scripts/reseed_remote.sh).
-- =====================================================
insert into auth.users (instance_id, id, aud, role, email, encrypted_password, email_confirmed_at, confirmation_token, recovery_token, email_change, email_change_token_new, raw_app_meta_data, raw_user_meta_data, created_at, updated_at) values ('00000000-0000-0000-0000-000000000000', '00000001-0000-4000-8000-000000000001', 'authenticated', 'authenticated', 'admin@rapatin.id', extensions.crypt((select admin_pw from seed_cfg), extensions.gen_salt('bf')), now(), '', '', '', '', '{"provider":"email","providers":["email"],"role":"admin"}'::jsonb, '{"name":"Admin Rapatin","role":"renter","phone":null,"campus":null}'::jsonb, now(), now());
insert into auth.identities (user_id, provider_id, identity_data, provider, created_at, updated_at, last_sign_in_at) values ('00000001-0000-4000-8000-000000000001', '00000001-0000-4000-8000-000000000001', '{"sub":"00000001-0000-4000-8000-000000000001","email":"admin@rapatin.id","email_verified":true}'::jsonb, 'email', now(), now(), now());
update public.profiles set created_at = now() where id = '00000001-0000-4000-8000-000000000001';
$seed$;
  r record;
begin
  -- `seed.random_ids=off` hanya untuk pgTAP (scripts/test_sql.sh), yang
  -- memakai UUID tetap lewat tests.id(); lainnya selalu acak.
  if coalesce(current_setting('seed.random_ids', true), 'on') <> 'off' then
    insert into seed_ids (old, new)
      select u, gen_random_uuid()::text from (
        select distinct m[1] as u
        from regexp_matches(body, '([0-9a-f]{8}-0000-4000-8000-[0-9a-f]{12})', 'g') as m
      ) d;
    for r in select old, new from seed_ids loop
      body := replace(body, r.old, r.new);
    end loop;
  end if;
  execute body;
end $seedrun$;
