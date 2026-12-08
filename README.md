# Rapatin

Proyek Mobile Technology 2026.

| No | NIM        | Nama                              |
|----|------------|-----------------------------------|
| 1  | 5051241027 | Alden Bintang Rafazha             |
| 2  | 5051241016 | Ahmad Ikhsan Maulana              |
| 3  | 5051241025 | Marchelo Putra Ramadhan           |
| 4  | 5051241012 | Muhammad Aprilivaldy Mardiansyah  |
| 5  | 5051241034 | Muh Nugraha Yubi Agfarizky        |
| 6  | 5051241017 | Dimas Fanza Saputra               |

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

Butuh Flutter 3.47+. Web dikembangkan lebih dulu; native (Android) menyusul.

```bash
flutter pub get
flutter run -d chrome --dart-define-from-file=env.demo.json                          # penyewa & mitra (data contoh)
flutter run -d chrome -t lib/main_admin.dart --dart-define-from-file=env.demo.json   # dashboard admin
```

Data contoh berasal dari backend in-memory (`USE_DUMMY=true`); **bukan default untuk rilis**: build rilis tanpa konfigurasi memakai Supabase dan menampilkan layar galat bila URL/kunci kosong. Build debug (`flutter run` polos) tanpa konfigurasi otomatis memakai mode demo. Pakai `env.demo.json` (demo) atau `.env.json` (Supabase). `scripts/build_web.sh demo` membangun versi demo. Akun demo: `docs/demo-accounts.md`. Konfigurasi build lewat `--dart-define-from-file=.env.json` (lihat `.env.json.example`); tidak ada rahasia di kode.

```bash
dart run build_runner build --delete-conflicting-outputs   # kode freezed/json
flutter analyze && flutter test
./scripts/test_sql.sh      # migrasi + seed + pgTAP di Postgres Docker sekali pakai
./scripts/build_web.sh     # build/web_app dan build/web_admin (+ noindex untuk admin)
```

## Struktur

- `lib/domain/`: model `freezed` + enum (penamaan Inggris, JSON snake_case).
- `lib/core/policy/`: aturan bisnis murni (`BookingPolicy`, `BookingRules`, `BusinessClock`); `lib/core/qris/`: kodek QRIS dan pembaca gambar QR.
- `lib/data/repositories/`: interface repository; `lib/data/dummy/`: backend in-memory + data contoh (sumber `supabase/seed.sql`).
- `lib/core/config`, `lib/core/di`: konfigurasi build dan `get_it`.
- `lib/features/`, `lib/widgets/`, `lib/admin/`: UI penyewa, mitra, dan admin. Semua membaca repository bersama (`deps`), tanpa data global.
- `supabase/`: skema, RPC, RLS, cron, storage, seed, dan tes pgTAP. Belum tersambung ke app; lihat `supabase/README.md`.
- `docs/`: `booking-rules.md`, `tech-stack.md`, `notifications.md`, `system-arch.md`, `erd_rapatin_v3.dbml`, `demo-accounts.md`.

## Status

Selesai dan teruji (`flutter analyze` bersih, 104 test, 184 assertion pgTAP, build web kedua target):
- aturan booking 5 langkah + reschedule, check-in, no-show, sengketa, payout, penalti (`docs/booking-rules.md`);
- backend in-memory bersama untuk tiga peran (booking penyewa langsung terlihat mitra dan admin);
- layar penyewa, mitra, dan admin di atas repository dan model Inggris;
- QRIS dinamis per booking dan halaman Pengaturan pembayaran admin;
- notifikasi in-app (tabel + stream) untuk penyewa dan mitra;
- paket Supabase (skema, RPC, RLS, cron, storage, seed, pgTAP), belum tersambung ke app.

Belum dikerjakan:
- integrasi Supabase (ganti `AppDependencies.dummy` dengan implementasi Supabase);
- fitur khusus native (`docs/tech-stack.md`).

Frame HP ±430 px dipakai di web untuk aplikasi penyewa/mitra. Panel dev (`DEMO_MODE`) hanya memajukan jam dan menjalankan cron.

## Dashboard admin (web)

Entrypoint terpisah `lib/main_admin.dart` (tidak ikut APK). URL memakai hash (`/#/verifikasi`) sehingga bisa dihosting statis. Halaman: Beranda, Verifikasi bayar, Verifikasi tempat, Refund, Pencairan mitra, Semua booking, Sengketa, Force majeure (massal per tempat dan tanggal), Log aktivitas, Pengaturan pembayaran (QRIS + rekening transfer keluar), Chat bantuan.
