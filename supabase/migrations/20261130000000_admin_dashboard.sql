-- =====================================================================
-- Rapatin: perubahan skema untuk dashboard admin (revisi tahap 1)
-- Sumber: "Daftar Perbaikan Admin Dashboard & ERD", poin B1–B4, B6, B8.
--
-- Jalankan SETELAH tabel dari docs/erd_rapatin_v2.dbml dibuat.
-- Aman dijalankan ulang: kolom memakai IF NOT EXISTS, kebijakan di-drop
-- dulu sebelum dibuat, fungsi memakai CREATE OR REPLACE.
--
-- PERHATIAN (bagian 3): migrasi ini MENGAKTIFKAN Row Level Security.
-- Setelah RLS aktif, penyewa dan mitra hanya bisa membaca/mengubah data
-- yang diizinkan kebijakan. Pastikan kebijakan penyewa & mitra sudah ada
-- (atau dibuat bersamaan) sebelum menjalankan ini di database yang sudah
-- dipakai aplikasi mobile.
--
-- Fungsi RPC aksi admin (admin_terima_pembayaran, dst., poin A12) dibuat
-- di tahap 2 bersama koneksi dashboard ke Supabase.
-- =====================================================================


-- ---------------------------------------------------------------------
-- 1. Kolom baru (B1–B4)
-- ---------------------------------------------------------------------

-- B1. Nominal & bank pengirim, diisi penyewa saat mengunggah bukti bayar.
alter table public.pembayaran
  add column if not exists nominal_transfer integer not null default 0,
  add column if not exists bank_pengirim varchar(50) not null default '';

-- B2. Rekening tujuan refund (diisi penyewa di form pembatalan) dan
--     no. referensi transfer refund (diisi admin).
alter table public.pembatalan
  add column if not exists bank_tujuan varchar(50) not null default '',
  add column if not exists no_rekening_tujuan varchar(50) not null default '',
  add column if not exists nama_rekening_tujuan varchar(150) not null default '',
  add column if not exists referensi_transfer varchar(100);

-- B3. No. referensi transfer ke mitra. Satu transfer bisa mencakup
--     beberapa booking, jadi nilainya boleh sama di beberapa baris.
alter table public.pencairan
  add column if not exists referensi_transfer varchar(100);

-- B4. Siapa dan kapan memverifikasi tempat.
alter table public.tempat
  add column if not exists diverifikasi_oleh uuid references public.profiles(id),
  add column if not exists diverifikasi_at timestamptz;

-- B5 sengaja TIDAK ada: enum booking_status tidak ditambah nilai refund.
-- Status refund dibaca dari pembatalan.status.


-- ---------------------------------------------------------------------
-- 2. Log aktivitas admin (B8). Diisi oleh fungsi RPC di tahap 2.
-- ---------------------------------------------------------------------

create table if not exists public.log_admin (
  id uuid primary key default gen_random_uuid(),
  id_admin uuid not null references public.profiles(id),
  aksi varchar(50) not null,  -- terima_pembayaran, tolak_pembayaran, refund, cairkan, verifikasi_tempat
  tabel varchar(50) not null,
  id_baris uuid not null,
  keterangan text,
  created_at timestamptz default now()
);

create index if not exists log_admin_created_at_idx
  on public.log_admin (created_at desc);


-- ---------------------------------------------------------------------
-- 3. is_admin() dan RLS untuk admin (B6)
-- ---------------------------------------------------------------------

-- SECURITY DEFINER supaya bisa membaca profiles tanpa terhalang RLS
-- profiles itu sendiri. search_path dikosongkan; semua nama ditulis lengkap.
create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.profiles
    where id = (select auth.uid())
      and role = 'admin'
  );
$$;

-- Hanya pengguna yang login yang perlu memanggilnya.
revoke execute on function public.is_admin() from public, anon;
grant execute on function public.is_admin() to authenticated;

-- Aktifkan RLS (lihat PERHATIAN di atas).
alter table public.profiles    enable row level security;
alter table public.organisasi  enable row level security;
alter table public.tempat      enable row level security;
alter table public.ruang       enable row level security;
alter table public.booking     enable row level security;
alter table public.pembayaran  enable row level security;
alter table public.pembatalan  enable row level security;
alter table public.pencairan   enable row level security;
alter table public.notifikasi  enable row level security;
alter table public.log_admin   enable row level security;

-- Matriks akses admin:
--   tabel        SELECT  UPDATE  INSERT
--   profiles       ya      -       -
--   organisasi     ya      -       -
--   tempat         ya      ya      -      (verifikasi)
--   ruang          ya      -       -
--   booking        ya      ya      -      (status)
--   pembayaran     ya      ya      -
--   pembatalan     ya      ya      -
--   pencairan      ya      ya      RPC
--   notifikasi     -       -       RPC
--   log_admin      ya      -       RPC
-- INSERT ke pencairan, notifikasi, dan log_admin hanya lewat fungsi RPC
-- (security definer), jadi tidak perlu kebijakan INSERT untuk admin.
-- `(select public.is_admin())` dibungkus select supaya dihitung sekali per
-- query, bukan per baris.

-- SELECT
drop policy if exists "admin_select" on public.profiles;
create policy "admin_select" on public.profiles
  for select to authenticated using ((select public.is_admin()));

drop policy if exists "admin_select" on public.organisasi;
create policy "admin_select" on public.organisasi
  for select to authenticated using ((select public.is_admin()));

drop policy if exists "admin_select" on public.tempat;
create policy "admin_select" on public.tempat
  for select to authenticated using ((select public.is_admin()));

drop policy if exists "admin_select" on public.ruang;
create policy "admin_select" on public.ruang
  for select to authenticated using ((select public.is_admin()));

drop policy if exists "admin_select" on public.booking;
create policy "admin_select" on public.booking
  for select to authenticated using ((select public.is_admin()));

drop policy if exists "admin_select" on public.pembayaran;
create policy "admin_select" on public.pembayaran
  for select to authenticated using ((select public.is_admin()));

drop policy if exists "admin_select" on public.pembatalan;
create policy "admin_select" on public.pembatalan
  for select to authenticated using ((select public.is_admin()));

drop policy if exists "admin_select" on public.pencairan;
create policy "admin_select" on public.pencairan
  for select to authenticated using ((select public.is_admin()));

drop policy if exists "admin_select" on public.log_admin;
create policy "admin_select" on public.log_admin
  for select to authenticated using ((select public.is_admin()));

-- UPDATE
drop policy if exists "admin_update" on public.tempat;
create policy "admin_update" on public.tempat
  for update to authenticated
  using ((select public.is_admin())) with check ((select public.is_admin()));

drop policy if exists "admin_update" on public.booking;
create policy "admin_update" on public.booking
  for update to authenticated
  using ((select public.is_admin())) with check ((select public.is_admin()));

drop policy if exists "admin_update" on public.pembayaran;
create policy "admin_update" on public.pembayaran
  for update to authenticated
  using ((select public.is_admin())) with check ((select public.is_admin()));

drop policy if exists "admin_update" on public.pembatalan;
create policy "admin_update" on public.pembatalan
  for update to authenticated
  using ((select public.is_admin())) with check ((select public.is_admin()));

drop policy if exists "admin_update" on public.pencairan;
create policy "admin_update" on public.pencairan
  for update to authenticated
  using ((select public.is_admin())) with check ((select public.is_admin()));


-- ---------------------------------------------------------------------
-- 4. Storage: bukti bayar (bucket privat payment-proofs)
-- ---------------------------------------------------------------------
-- Bucket dibuat lewat dashboard Supabase (Storage → New bucket,
-- nama "payment-proofs", Public: off). Struktur path: <uid penyewa>/<file>.

-- Penyewa hanya boleh mengunggah ke foldernya sendiri.
drop policy if exists "penyewa_upload_bukti_sendiri" on storage.objects;
create policy "penyewa_upload_bukti_sendiri" on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'payment-proofs'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

-- Penyewa boleh melihat bukti miliknya sendiri.
drop policy if exists "penyewa_baca_bukti_sendiri" on storage.objects;
create policy "penyewa_baca_bukti_sendiri" on storage.objects
  for select to authenticated
  using (
    bucket_id = 'payment-proofs'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

-- Admin boleh membaca semua bukti (dashboard memakai createSignedUrl).
drop policy if exists "admin_baca_bukti" on storage.objects;
create policy "admin_baca_bukti" on storage.objects
  for select to authenticated
  using (bucket_id = 'payment-proofs' and (select public.is_admin()));
