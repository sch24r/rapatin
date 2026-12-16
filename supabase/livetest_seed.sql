-- Akun, organisasi, venue, dan ruang KHUSUS untuk live test (test/live/live_e2e_test.dart).
-- Dijalankan scripts/reseed_remote.sh --with-livetest SETELAH seed. Sandi TIDAK ada di
-- repo: skrip mengganti __LIVETEST_PW__ dari variabel lingkungan LIVETEST_PW.
-- Bukan data demo: jangan ikut diseed ke lingkungan lokal/pengembangan.
-- Semua UUID acak (gen_random_uuid); tes mencarinya lewat nama dan login.

do $livetest$
declare
  uid_p uuid := gen_random_uuid();
  uid_m uuid := gen_random_uuid();
  v_id  uuid := gen_random_uuid();
begin
  insert into auth.users (instance_id, id, aud, role, email, encrypted_password, email_confirmed_at, confirmation_token, recovery_token, email_change, email_change_token_new, raw_app_meta_data, raw_user_meta_data, created_at, updated_at) values
    ('00000000-0000-0000-0000-000000000000', uid_p, 'authenticated', 'authenticated', 'livetest.penyewa@rapatin.id', extensions.crypt('__LIVETEST_PW__', extensions.gen_salt('bf')), now(), '', '', '', '', '{"provider":"email","providers":["email"]}'::jsonb, '{"name":"LIVE-TEST Penyewa","role":"renter","phone":null,"campus":null}'::jsonb, now(), now()),
    ('00000000-0000-0000-0000-000000000000', uid_m, 'authenticated', 'authenticated', 'livetest.mitra@rapatin.id', extensions.crypt('__LIVETEST_PW__', extensions.gen_salt('bf')), now(), '', '', '', '', '{"provider":"email","providers":["email"]}'::jsonb, '{"name":"LIVE-TEST Mitra","role":"partner","phone":"081200000000","campus":null}'::jsonb, now(), now());

  insert into auth.identities (user_id, provider_id, identity_data, provider, created_at, updated_at, last_sign_in_at) values
    (uid_p, uid_p::text, jsonb_build_object('sub', uid_p, 'email', 'livetest.penyewa@rapatin.id', 'email_verified', true), 'email', now(), now(), now()),
    (uid_m, uid_m::text, jsonb_build_object('sub', uid_m, 'email', 'livetest.mitra@rapatin.id', 'email_verified', true), 'email', now(), now(), now());

  -- Profil dibuat trigger handle_new_user; lengkapi data mitra.
  update public.profiles set partner_position = 'Pemilik', bank_name = 'BCA',
    bank_account_number = '0000000001', bank_account_name = 'LIVE TEST MITRA'
  where id = uid_m;

  insert into public.organizations (owner_id, name, type, position) values
    (uid_p, 'LIVE-TEST Organisasi', 'Organisasi', 'Ketua');

  insert into public.venues (id, partner_id, name, area, address, description, open_minute, close_minute, verification) values
    (v_id, uid_m, 'LIVE-TEST Venue', 'Gubeng',
     'Jl. Uji Coba 1, Surabaya (khusus pengujian otomatis)', 'Venue khusus live test. Bukan tempat sungguhan.', 600, 1320, 'verified');

  insert into public.rooms (venue_id, name, capacity_min, capacity_max, hourly_rate, min_order_per_person, max_duration_hours) values
    (v_id, 'Uji A', 2, 20, 50000, 10000, 3),
    (v_id, 'Uji B', 2, 12, 20000, 0, 3);

  insert into public.venue_contacts (venue_id, phone, whatsapp) values
    (v_id, '081200000000', '081200000000');
end $livetest$;
