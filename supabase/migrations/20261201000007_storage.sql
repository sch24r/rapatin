-- =====================================================================
-- 0007 — Storage. Path: <bucket>/<uid pengunggah>/<berkas>.
-- Kolom *_paths di tabel menyimpan "<bucket>/<name>".
-- =====================================================================

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types) values
  ('venue-assets', 'venue-assets', true, 5242880, array['image/jpeg', 'image/png', 'image/webp']),
  ('payment-proofs', 'payment-proofs', false, 5242880, array['image/jpeg', 'image/png']),
  ('dispute-evidence', 'dispute-evidence', false, 5242880, array['image/jpeg', 'image/png']),
  ('payout-proofs', 'payout-proofs', false, 5242880, array['image/jpeg', 'image/png', 'application/pdf'])
on conflict (id) do nothing;

-- venue-assets: publik dibaca; mitra menulis di foldernya.
create policy venue_assets_partner_write on storage.objects
  for insert to authenticated with check (
    bucket_id = 'venue-assets' and (storage.foldername(name))[1] = (select auth.uid())::text
  );
create policy venue_assets_partner_update on storage.objects
  for update to authenticated using (
    bucket_id = 'venue-assets' and (storage.foldername(name))[1] = (select auth.uid())::text
  );
create policy venue_assets_partner_delete on storage.objects
  for delete to authenticated using (
    bucket_id = 'venue-assets' and (storage.foldername(name))[1] = (select auth.uid())::text
  );

-- payment-proofs: penyewa unggah & baca miliknya; admin baca semua.
create policy payment_proofs_renter_insert on storage.objects
  for insert to authenticated with check (
    bucket_id = 'payment-proofs' and (storage.foldername(name))[1] = (select auth.uid())::text
  );
create policy payment_proofs_read on storage.objects
  for select to authenticated using (
    bucket_id = 'payment-proofs'
    and ((storage.foldername(name))[1] = (select auth.uid())::text or (select public.is_admin()))
  );

-- dispute-evidence: pengunggah, admin, dan pihak lawan pada booking yang sama.
create policy dispute_evidence_insert on storage.objects
  for insert to authenticated with check (
    bucket_id = 'dispute-evidence' and (storage.foldername(name))[1] = (select auth.uid())::text
  );
create policy dispute_evidence_read on storage.objects
  for select to authenticated using (
    bucket_id = 'dispute-evidence' and (
      (storage.foldername(name))[1] = (select auth.uid())::text
      or (select public.is_admin())
      or exists (
        select 1 from public.disputes d
        join public.bookings b on b.id = d.booking_id
        where ('dispute-evidence/' || name) = any (d.evidence_paths || d.partner_evidence_paths)
          and (b.venue_id in (select public.my_venue_ids()) or b.renter_id = (select auth.uid()))
      )
    )
  );

-- payout-proofs: admin menulis; mitra membaca bukti payout miliknya.
create policy payout_proofs_admin_write on storage.objects
  for insert to authenticated with check (bucket_id = 'payout-proofs' and (select public.is_admin()));
create policy payout_proofs_read on storage.objects
  for select to authenticated using (
    bucket_id = 'payout-proofs' and (
      (select public.is_admin())
      or exists (select 1 from public.payouts p
                 where p.partner_id = (select auth.uid()) and p.proof_path = ('payout-proofs/' || name))
    )
  );
