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

Butuh Flutter 3.47+, Android SDK, dan NDK `30.0.16248370` (pasang lewat Android Studio → SDK Manager → SDK Tools → NDK).

```bash
flutter pub get
flutter run
```

Struktur kode:

- `lib/core/theme/`: token warna, spasi, radius, dan text style dari Design System Figma.
- `lib/widgets/`: komponen bersama (kartu, chip, badge status, slip reservasi, bottom nav).
- `lib/features/auth/`: splash, pilih peran, login, daftar, lupa password, profil organisasi.
- `lib/features/penyewa/`: beranda, cari, detail tempat, pilih slot, checkout, QRIS, status booking.
- `lib/features/mitra/`: beranda, booking masuk, jadwal, kelola tempat, promo, pendapatan, laporan.
- `lib/data/`: model dan data contoh (nanti diganti Supabase).

## Dashboard admin (web)

Dashboard admin ada di project yang sama, dengan entrypoint terpisah (`lib/main_admin.dart`). Kodenya tidak ikut masuk ke APK Android.

```bash
flutter run -d chrome -t lib/main_admin.dart          # mode pengembangan
flutter build web -t lib/main_admin.dart -o build/admin_web   # build statis
```

Isi `lib/admin/`:

- `admin_theme.dart`: token visual dashboard. Semua warna diambil dari `AppColors`, jadi sewarna dengan app (aksen cokelat kopi `#6F4E37`).
- `admin_data.dart`: model (verifikasi bayar, verifikasi tempat, refund, pencairan, chat) dan `batasPembatalan`. Nama status mengikuti ERD.
- `data/admin_repository.dart`: antarmuka `AdminRepository` (muat data + aksi admin). Sekarang dipakai `DummyAdminRepository` (data contoh di memori, termasuk tiruan RPC dan pg_cron). Di tahap 2 cukup menambah implementasi Supabase lalu memasangnya di `AdminApp`.
- `data/auth_service.dart`: antarmuka `AuthService`. Sekarang `DummyAuthService`; akun demonya tertulis di halaman masuk. Sesi demo hanya di memori, jadi memuat ulang halaman berarti masuk lagi.
- `admin_store.dart`: `AdminStore` (Provider) menyimpan hasil repository, status memuat/gagal, dan angka turunan (pendapatan, label status). Dibaca dengan `context.watch<AdminStore>()`.
- `admin_shell.dart`: sidebar, profil + tombol keluar, dan tampilan memuat/gagal. `admin_app.dart`: routing `go_router` (URL hash, mis. `/#/verifikasi`); halaman selain `/login` butuh masuk.
- `pages/`: Masuk, Beranda (antrian tugas), Verifikasi bayar, Verifikasi tempat, Refund, Pencairan mitra, Semua booking, Chat bantuan.

Logika uang (pendapatan Rapatin, batas pembatalan, refund, pencairan, job pg_cron) diuji di `test/admin_logic_test.dart` (`flutter test`).

Model dan rumus biaya (`Booking.total`, `bersih`, fee) diambil dari `lib/data/models.dart`, jadi angkanya selalu sama dengan app.

Perubahan skema untuk dashboard (kolom baru, `log_admin`, `is_admin()`, RLS admin, kebijakan Storage bukti bayar) ada di `supabase/migrations/`. Baca catatan di bagian atas file sebelum menjalankannya, karena migrasi itu mengaktifkan RLS.

Layar Detail booking punya panel **Simulasi demo** untuk memajukan status (mitra menerima, admin verifikasi, dan seterusnya) saat presentasi, karena backend belum tersambung.
