# Supabase — paket skema Rapatin

Paket ini teruji di Postgres sekali pakai (pgTAP). Aplikasi penyewa dan mitra serta dashboard admin memakai repository Supabase di `lib/data/supabase/` saat dijalankan dengan konfigurasi proyek yang sesuai. Lihat bagian *Menyambungkan app*.

| Berkas | Isi |
|---|---|
| `migrations/…01_schema.sql` | enum, tabel (Inggris), constraint (exclusion anti double-booking, kode unik, hash bukti) |
| `…02_helpers.sql` | peran, jam operasional WIB, QRIS (CRC16/TLV), notifikasi, ketersediaan slot |
| `…03_rpc_booking.sql` | RPC alur booking, pembayaran, pembatalan, reschedule, check-in, sengketa |
| `…04_rpc_admin.sql` | payout, QRIS (`set_qris`/`clear_qris`), rekening transfer keluar, verifikasi tempat |
| `…05_cron.sql` | `run_scheduled_jobs()` + jadwal `pg_cron` tiap menit |
| `…06_rls.sql` | RLS lengkap + pendaftaran akun + izin fungsi |
| `…07_storage.sql` | bucket `venue-assets`, `payment-proofs`, `dispute-evidence`, `payout-proofs` |
| `…08_realtime.sql` | publikasi Realtime |
| `20261216100000_recipient_qris_enums.sql`, `20261216100100_recipient_lock_qris_versions.sql` | `qris_versions` + kunci versi QRIS per booking/ganti rugi, rekening terkunci per payout/ganti rugi, `partner_no_account`, `refund_account_locked`, `admin_correct_recipient` (+ `recipient_corrections`), `move_*_qris`, `cancel_bookings_by_qris` |
| `…09_archive.sql` | "hapus" = arsip: kolom `archived_at`/`dismissed_at`/`deleted_at`, RPC `archive_*`, `dismiss_*`, `delete_account`, guard booking berjalan, RLS riwayat; plus `rate_booking`, `send_support_message`/`mark_support_read`, `set_payout_account`, `force_majeure_bulk`, `venue_favorites`, bucket `avatars`, Realtime tambahan |
| `seed.sql` | **dibangkitkan** (`flutter test tool/gen_seed.dart`); jangan diedit manual |
| `tests/database/*.sql` | pgTAP: alur RPC, matriks RLS, job & sengketa, QRIS & jam operasional, arsip & hapus akun |
| `local/support/` | tiruan skema `auth`/`storage` untuk Postgres biasa (hanya pengujian) |

## Menjalankan

```bash
./scripts/test_sql.sh              # Docker: migrasi + seed + pgTAP di Postgres sekali pakai
supabase link --project-ref <ref>
supabase db push --remote --dry-run  # tinjau migrasi untuk proyek tertaut (CLI v3)
supabase db push --remote            # terapkan migrasi ke Supabase Cloud
```

`pg_cron` harus aktif (Dashboard → Database → Extensions) agar job terjadwal berjalan. Akun admin dibuat lewat seed atau dashboard dengan `app_metadata.role = 'admin'`.

### Reseed penuh proyek cloud

`ADMIN_PW=... scripts/reseed_remote.sh [--mode minimal|demo] [--backup] [--with-livetest]` mengosongkan SEMUA data (pengguna, tabel, berkas Storage, riwayat migrasi) lalu menerapkan ulang migrasi + seed, dan berhenti bila pemeriksaan akhir gagal. Yang perlu diketahui:

- `--mode minimal` (bawaan; produksi): hanya akun admin (`seed_minimal.sql`). Tidak ada tempat, booking, QRIS, atau akun demo.
- `--mode demo`: data demo lengkap (`seed.sql`), wajib `DEMO_PW`; berkas bukti contoh diunggah ke Storage untuk setiap path yang dirujuk baris seed.
- Semua UUID diacak saat seed berjalan; sandi (`ADMIN_PW`, `DEMO_PW`) hanya dari env dan masuk lewat konfigurasi sesi, tidak ada di repo. Tanpa konfigurasi (lokal/CI) sandi bawaan `rapatin-demo`. `scripts/test_sql.sh` memakai UUID tetap (`seed.random_ids=off`) karena pgTAP memakai `tests.id()`.

- Policy `storage.objects` hidup di skema `storage`, jadi tidak ikut `drop schema public`; `supabase/local/support/reseed_wipe.sql` membuangnya (tanpa itu migrasi 07 gagal "already exists" setelah data sudah hilang).
- Berkas Storage dibersihkan lewat Storage API (`supabase --experimental storage rm -r`), karena tabel storage dilindungi trigger. Bila Storage tidak kosong, skrip berhenti sebelum menyentuh database.
- `--with-livetest` menambah akun/venue uji (`supabase/livetest_seed.sql`); sandi lewat env `LIVETEST_PW`, tidak pernah di repo.
- `supabase/local/support/reseed_verify.sql`: anon tak bisa menjalankan fungsi SECURITY DEFINER, Realtime memuat `renter_warnings` dan `partner_penalties`, 5 bucket, 16 policy storage, RLS aktif di semua tabel.

Aturan bisnis: `docs/booking-rules.md`. Angka yang sama ada di `platform_settings` dan `lib/core/policy/booking_policy.dart`.


## Menyambungkan app

1. Tautkan proyek Supabase dan terapkan migrasi dengan perintah di atas. Gunakan `seed.sql` bila perlu data contoh di lingkungan pengembangan.
2. Salin `.env.json.example` → `.env.json` (diabaikan git), isi `SUPABASE_URL` dan `SUPABASE_PUBLISHABLE_KEY`. `USE_DUMMY=false` memilih backend Supabase; `DEMO_MODE=false` mematikan panel dev dan petunjuk akun demo.
3. Jalankan: `flutter run --dart-define-from-file=.env.json` (penyewa/mitra) atau `flutter run -d chrome -t lib/main_admin.dart --dart-define-from-file=.env.json` (admin).
4. Auth: bila "Confirm email" aktif, pendaftaran menampilkan pesan "Cek emailmu" (tanpa sesi). Akun admin dibuat manual dengan `app_metadata.role = 'admin'`.

Cara kerja di sisi app:
- `setupBackend()` (`service_locator.dart`) memilih dummy/Supabase, mengambil selisih jam server (`server_now()`), dan memulihkan sesi (`AuthRepository.restore`). Splash langsung ke beranda sesuai peran bila sesi ada.
- Semua `DateTime` domain = jam dinding WIB. `baris()` mengubah `timestamptz` dari server ke WIB; parameter waktu ke RPC memakai `wibKeIso`.
- Galat Postgres/Auth dipetakan ke `RuleViolation`/`ConnectionFailure` (`guard`), memakai teks `raise exception '<kode>'`.
- Berkas: `SupabaseFileStorage` mengunggah ke `<bucket>/<uid>/<acak>.<ext>` dan menyimpan path itu di kolom. Bucket privat dibaca dengan sesi pengguna (RLS Storage).
- Realtime: `RealtimeSignal` memicu muat ulang per kelompok tabel; tabel harus ada di publikasi (`…08`, `…09`).

`AdminRepository.load()` membaca tiap tabel per halaman 1000 baris (`range`) sampai habis. Snapshot penuh tetap dimuat ke memori; bila data sudah ratusan ribu baris, pindahkan ringkasan dashboard ke RPC agregat.

## Autentikasi: tautan email (daftar & lupa kata sandi)

Alur di app: tautan email → app memproses (`SupabaseAuthRepository.handleAuthLink`)
→ layar **Email terkonfirmasi**, **Buat kata sandi baru**, atau **Tautan tidak
berlaku** (kedaluwarsa / sudah dipakai / dibuka di browser lain). Kirim ulang email
konfirmasi tersedia di layar "Cek emailmu".

Pengaturan dashboard (tidak bisa lewat migrasi) — Authentication → URL Configuration:

- **Site URL**: origin web produksi (lokal: `http://localhost:3000`).
- **Redirect URLs**: `http://localhost:*` (dev), origin produksi, `rapatin://auth-callback` (Android).
  Origin yang tidak terdaftar diganti Supabase dengan Site URL.

Catatan:

- Web dev harus jalan di port tetap: `flutter run -d chrome --web-port=3000 --dart-define-from-file=.env.json`
  (atau konfigurasi "Rapatin (web :3000)" di VS Code). Port acak membuat tautan menuju origin lain.
- Alur PKCE menyimpan *code verifier* di browser yang meminta. Tautan harus dibuka di
  **browser & profil yang sama**; kalau tidak, app menampilkan "Tautan tidak berlaku".
- Tautan sekali pakai. Pemindai tautan email (Gmail/antivirus) yang membukanya lebih dulu
  menghabiskannya → `otp_expired`. Pencegahnya: templat email berbasis `token_hash`
  (tanpa verifier, bisa dibuka di perangkat lain), app sudah mendukungnya:
  - Confirm signup: `{{ .SiteURL }}/?token_hash={{ .TokenHash }}&type=signup`
  - Reset password: `{{ .SiteURL }}/?token_hash={{ .TokenHash }}&type=recovery`
  Tempel di Authentication → Email Templates.
- Aktifkan *Leaked password protection* di Authentication → Providers → Email.
