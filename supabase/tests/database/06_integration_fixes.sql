-- Migrasi 10: Realtime, MIME WebP, hapus berkas yatim, advisor keamanan.
select * from no_plan();

-- Realtime: semua tabel yang di-subscribe app terpublikasi.
select bag_eq(
  $$select tablename::text from pg_publication_tables
    where pubname = 'supabase_realtime' and schemaname = 'public'
      and tablename in ('venue_favorites','rooms','menu_items','promos','promo_rooms','slot_blocks','venue_contacts',
                        'bookings','payments','venues','organizations','ratings','notifications','payouts',
                        'cancellations','disputes','reschedule_requests','support_threads','support_messages')$$,
  $$values ('venue_favorites'),('rooms'),('menu_items'),('promos'),('promo_rooms'),('slot_blocks'),('venue_contacts'),
           ('bookings'),('payments'),('venues'),('organizations'),('ratings'),('notifications'),('payouts'),
           ('cancellations'),('disputes'),('reschedule_requests'),('support_threads'),('support_messages')$$,
  'semua tabel yang di-subscribe terpublikasi');

-- MIME
select ok((select 'image/webp' = any (allowed_mime_types) from storage.buckets where id = 'payment-proofs'), 'payment-proofs menerima WebP');
select ok((select 'image/webp' = any (allowed_mime_types) from storage.buckets where id = 'dispute-evidence'), 'dispute-evidence menerima WebP');

-- Hapus berkas yatim: pemilik boleh, selama belum dirujuk.
insert into storage.buckets (id, name) values ('payment-proofs', 'payment-proofs'), ('dispute-evidence', 'dispute-evidence') on conflict (id) do nothing;
insert into storage.objects (bucket_id, name) values
  ('payment-proofs',   tests.renter(1)::text || '/yatim.jpg'),
  ('dispute-evidence', tests.renter(1)::text || '/yatim.jpg'),
  ('dispute-evidence', tests.renter(4)::text || '/0000000b-0000-4000-8000-000000000001-1.jpg');

select is(tests.dml(tests.renter(2), format($q$delete from storage.objects where bucket_id = 'payment-proofs' and name = %L$q$, tests.renter(1)::text || '/yatim.jpg')), 0,
  'pengguna lain tidak bisa menghapus berkas bukti bayar orang lain');
select is(tests.dml(tests.renter(1), format($q$delete from storage.objects where bucket_id = 'payment-proofs' and name = %L$q$, tests.renter(1)::text || '/yatim.jpg')), 1,
  'pemilik menghapus bukti bayar yatim');
select is(tests.dml(tests.renter(1), format($q$delete from storage.objects where bucket_id = 'dispute-evidence' and name = %L$q$, tests.renter(1)::text || '/yatim.jpg')), 1,
  'pemilik menghapus bukti sengketa yatim');
select is(tests.dml(tests.renter(4), format($q$delete from storage.objects where bucket_id = 'dispute-evidence' and name = %L$q$, tests.renter(4)::text || '/0000000b-0000-4000-8000-000000000001-1.jpg')), 0,
  'bukti sengketa yang sudah diajukan tidak bisa dihapus');

-- venue-assets & avatars: pemilik harus bisa MELIHAT berkasnya (Storage API
-- mencari objek di bawah RLS sebelum menghapus/memperbarui).
insert into storage.buckets (id, name) values ('venue-assets','venue-assets'), ('avatars','avatars') on conflict (id) do nothing;
insert into storage.objects (bucket_id, name) values
  ('venue-assets', tests.partner(1)::text || '/foto.jpg'),
  ('avatars', tests.renter(1)::text || '/av.jpg');
select is(tests.as_user(tests.partner(1), format($q$select count(*) from storage.objects where bucket_id='venue-assets' and name=%L$q$, tests.partner(1)::text || '/foto.jpg'))::int, 1,
  'mitra melihat foto di foldernya');
select is(tests.as_user(tests.partner(2), format($q$select count(*) from storage.objects where bucket_id='venue-assets' and name=%L$q$, tests.partner(1)::text || '/foto.jpg'))::int, 0,
  'mitra lain tidak melihat foto itu lewat API');
select is(tests.as_user(tests.renter(1), format($q$select count(*) from storage.objects where bucket_id='avatars' and name=%L$q$, tests.renter(1)::text || '/av.jpg'))::int, 1,
  'pemilik melihat avatarnya');
select is(tests.dml(tests.partner(1), format($q$delete from storage.objects where bucket_id='venue-assets' and name=%L$q$, tests.partner(1)::text || '/foto.jpg')), 1,
  'mitra menghapus fotonya sendiri');

-- Advisor keamanan
select ok((select proconfig::text like '%search_path%' from pg_proc where proname = 'server_now'), 'server_now punya search_path tetap');
select ok(not has_function_privilege('anon', 'public.guard_booking_target()', 'execute'), 'anon tak bisa memanggil guard_booking_target');
select ok(not has_function_privilege('authenticated', 'public.guard_booking_target()', 'execute'), 'authenticated tak bisa memanggil guard_booking_target');

select * from finish();
rollback;
