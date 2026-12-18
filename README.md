# Rapatin

Proyek Mobile Technology 2026.

| No | NRP        | Nama                             | GitHub             |
|:--:|:----------:|:---------------------------------| :----------------- |
| 1  | 5051241027 | Alden Bintang Rafazha            | Aldemor7           |
| 2  | 5051241016 | Ahmad Ikhsan Maulana             | AhmadIkhsanMaulana |
| 3  | 5051241025 | Marchelo Putra Ramadhan          | sch24r             |
| 4  | 5051241012 | Muhammad Aprilivaldy Mardiansyah | aprilivaldy        |
| 5  | 5051241034 | Muh Nugraha Yubi Agfarizky       | Hugoagfarizky      |
| 6  | 5051241017 | Dimas Fanza Saputra              | dimasfanzasaputra  |

# Dokumentasi QA

Dokumentasi pengujian aplikasi Rapatin Role Penyewa dan Role Mitra dapat diakses melalui link di bawah:
[Dokumentasi QA Rapatin](https://docs.google.com/spreadsheets/d/1D-OZgZMaywoNS0OxwB2LRFIbQWMlzlPmBckO_6zNMnU/edit?usp=sharing)

## Mulai berkontribusi

```bash
git clone https://github.com/sch24r/rapatin.git
cd rapatin
```

1. Selalu `git pull` sebelum mulai bekerja.
2. Buat branch baru untuk setiap fitur: `git checkout -b nama-fitur`.
3. Commit, push branch-nya, lalu buka Pull Request ke `main`.

## Menjalankan aplikasi (Flutter)

Butuh Flutter 3.47+ (Dart SDK `^3.13.7`). Aplikasi berjalan di Web dan Android (`lib/main.dart`, dengan deep link `rapatin://auth-callback`), sedangkan admin dashboard berjalan di Web (`lib/main_admin.dart`).

```bash
flutter pub get
flutter run -d chrome --web-port=3000 --dart-define-from-file=env.demo.json                          # penyewa & mitra (dummy data)
flutter run -d chrome --web-port=3001 -t lib/main_admin.dart --dart-define-from-file=env.demo.json   # admin dashboard
```

Data contoh berasal dari in-memory backend (`USE_DUMMY=true`); **bukan default untuk release**: release build tanpa konfigurasi memakai Supabase dan menampilkan error screen bila URL/key kosong. Debug build (`flutter run` polos) tanpa konfigurasi otomatis memakai demo mode. Pakai `env.demo.json` (demo) atau `.env.json` (Supabase, salin dari `.env.json.example`); tidak ada secret di source code. Akun demo ada di `docs/demo-accounts.md` dan konfigurasi VS Code tersedia di `.vscode/launch.json`.

```bash
dart run build_runner build --delete-conflicting-outputs   # codegen freezed/json_serializable
flutter test tool/gen_seed.dart                            # generate supabase/seed*.sql dari seed_data.dart
flutter analyze && flutter test
./scripts/test_sql.sh                                      # migration + seed + pgTAP di ephemeral Postgres Docker
./scripts/test_reseed.sh                                   # test alur reseed (demo, no_qris, wipe, minimal) di Docker
./scripts/build_web.sh                                     # build/web_app dan build/web_admin (+ noindex untuk admin; tambah `demo` untuk env.demo.json)
```

> Untuk `test_sql.sh` dan `test_reseed.sh`, build local Docker image sekali dari `supabase/local/Dockerfile` (`docker build -t rapatin-pg17-pgtap:latest supabase/local`). Untuk reseed Supabase Cloud, lihat `scripts/reseed_remote.sh` dan `.env.reseed.example` (`--mode minimal|demo`, `--backup`).

## Struktur

- `lib/domain/`: model `freezed` + enum (English naming, JSON `snake_case`).
- `lib/core/`: `policy/` (`BookingPolicy`, `BookingRules`, `BusinessClock`), `qris/` (`QrisCodec`, QR image decoder), `config/`, `di/` (`get_it`), `storage/` (`FileStorage`, `SupabaseFileStorage`), `theme/`, dan utilities (`errors`, `wib`, `validators`, `rincian_penalti`, wrapper image saver, share, dan web camera).
- `lib/data/`: `repositories/` (interfaces), `dummy/` (in-memory backend + `seed_data.dart`), `supabase/` (Supabase repository implementations + mappers).
- `lib/features/`, `lib/widgets/`, `lib/app/`: UI & routing (`go_router`) untuk `auth`, `penyewa`, `mitra`, `bantuan`, dan `shared` (notifications, reviews). Semua membaca shared repositories (`deps`).
- `lib/admin/`: web admin dashboard (`admin_app.dart`, `admin_shell.dart`, `admin_store.dart`, `pages/`, `data/auth_service.dart`, `koreksi_rekening.dart`).
- `supabase/`: 28 SQL migrations (schema, helpers, booking/admin RPC, `pg_cron`, RLS, storage, realtime, soft-archive, partial payment, two-way dispute, QRIS/recipient lock, payout account history, venue facilities sync), generated `seed*.sql`, `tests/database/*.sql` (16 pgTAP test files), dan `local/` (Dockerfile + stubs/local test scripts). Lihat `supabase/README.md`.
- `tool/` & `scripts/`: seed generator (`tool/gen_seed.dart`, `tool/seed_sql.dart`), web build (`build_web.sh`), SQL & reseed tests (`test_sql.sh`, `test_reseed.sh`), cloud reseed (`reseed_remote.sh`), dan DBML generator (`gen_dbml.py`).
- `docs/`: `booking-rules.md`, `tech-stack.md`, `notifications.md`, `system-arch.md`, `demo-accounts.md`, `erd_rapatin_v3.dbml`, serta diagram assets (`gambar_erd_rapatin_v3.png`, `gambar_system_arch.png`, `mermaid-diagram*.svg`).
- `.github/workflows/`: `ci.yml` (Flutter analyze & test, codegen & seed freshness check, demo web build, `test_sql.sh`, `test_reseed.sh`), `deploy-web.yml` (deploy 2 Vercel projects dari `main`), dan `release.yml` (signed release APK build pada tag `v*` / manual trigger).

## Status

Sudah diimplementasikan:
- booking rules lengkap (`docs/booking-rules.md`): 5-step flow, minimum room rate & minimum order per person (`min_room_rate` / `min_order_per_person`), full & partial payment (`partially_paid` + top-up QRIS + nominal correction), reschedule, check-in, no-show, cancellation, force majeure, payout, partner penalty, renter warning, serta two-way dispute (24h response window, damages, private evidence);
- per-transaction lock: versi QRIS (`qris_versions`, recipient name/NMID dari tag 59), payout/damages bank account snapshot, refund account lock, serta admin recipient correction dengan bukti thread Bantuan;
- shared in-memory backend dan Supabase repository implementation untuk aplikasi penyewa/mitra dan admin dashboard;
- UI penyewa, mitra, dan admin di atas repository dan model Inggris, termasuk venue reviews & replies (opsi anonim), favorites, safe soft-archive/delete account, PDF report export mitra, save image to gallery (`gal`), dan auth email link flow;
- dynamic QRIS per booking/top-up/damages dan halaman Pengaturan pembayaran admin;
- in-app notifications (`notifications` + Supabase Realtime) untuk penyewa dan mitra;
- paket SQL Supabase + 16 pgTAP test files dan local reseed flow verification;
- GitHub Actions CI/CD: lint & test (`ci.yml`), web deploy ke Vercel (`deploy-web.yml`), dan signed Android release APK (`release.yml`).
- Mobile frame ±430 px dipakai di web untuk aplikasi penyewa/mitra. Dev panel (`DEMO_MODE`) hanya memajukan mock clock dan menjalankan cron.

## Admin dashboard (web)

Entrypoint terpisah `lib/main_admin.dart` (tidak ikut APK). Menggunakan hash URL (`/#/verifikasi`) sehingga bisa di-host sebagai static site (`build/web_admin` menyertakan `noindex` config). Halaman: Beranda, Verifikasi bayar, Verifikasi tempat, Refund, Pencairan mitra, Sengketa, Semua booking, Force majeure (massal per tempat dan tanggal), Ulasan, Pengguna, Log aktivitas, Pengaturan pembayaran (QRIS + rekening transfer keluar), Chat bantuan.
