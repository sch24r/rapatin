-- Storage API mencari objek di bawah RLS pemanggil sebelum menghapus/memperbarui.
-- venue-assets dan avatars (bucket publik) tak punya kebijakan SELECT untuk
-- pengguna login, jadi remove()/update() oleh pemilik diam-diam tak berefek:
-- foto tempat/avatar lama tak pernah terhapus. Pemilik boleh melihat berkas di
-- foldernya sendiri (baca publik lewat URL tak terpengaruh).
create policy venue_assets_owner_select on storage.objects
  for select to authenticated using (
    bucket_id = 'venue-assets' and (storage.foldername(name))[1] = (select auth.uid())::text
  );
create policy avatars_owner_select on storage.objects
  for select to authenticated using (
    bucket_id = 'avatars' and (storage.foldername(name))[1] = (select auth.uid())::text
  );
