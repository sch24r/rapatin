-- =====================================================================
-- Perbaikan integrasi app ↔ Supabase (hasil audit repository vs skema)
--  1. Realtime: tabel yang di-subscribe app tapi belum terpublikasi
--  2. Storage: WebP diizinkan (app sudah menerimanya) + hapus berkas yatim
--  3. Advisor keamanan: search_path server_now, cabut EXECUTE fungsi trigger
-- =====================================================================

-- 1. Realtime (aman dijalankan ulang)
do $$
declare t text;
begin
  foreach t in array array[
    'venue_favorites', 'rooms', 'menu_items', 'promos', 'promo_rooms',
    'slot_blocks', 'venue_contacts'
  ] loop
    if not exists (
      select 1 from pg_publication_tables
      where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = t
    ) then
      execute format('alter publication supabase_realtime add table public.%I', t);
    end if;
  end loop;
end $$;

-- 2a. WebP pada bukti bayar & bukti sengketa.
update storage.buckets
   set allowed_mime_types = array['image/jpeg', 'image/png', 'image/webp']
 where id in ('payment-proofs', 'dispute-evidence');

-- 2b. Pengunggah boleh menghapus berkas miliknya selama BELUM dirujuk data
-- apa pun (pembersihan berkas yatim saat RPC gagal). Bukti yang sudah diajukan
-- tidak bisa dihapus.
create policy payment_proofs_delete_orphan on storage.objects
  for delete to authenticated using (
    bucket_id = 'payment-proofs'
    and (storage.foldername(name))[1] = (select auth.uid())::text
    and not exists (
      select 1 from public.payments p where p.proof_path = ('payment-proofs/' || name)
    )
  );

create policy dispute_evidence_delete_orphan on storage.objects
  for delete to authenticated using (
    bucket_id = 'dispute-evidence'
    and (storage.foldername(name))[1] = (select auth.uid())::text
    and not exists (
      select 1 from public.disputes d
      where ('dispute-evidence/' || name) = any (d.evidence_paths || d.partner_evidence_paths)
    )
  );

-- 3. Advisor keamanan
create or replace function public.server_now() returns timestamptz
language sql stable set search_path = '' as $$ select now() $$;

revoke execute on function public.guard_booking_target() from public, anon, authenticated;
