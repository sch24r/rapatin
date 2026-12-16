# Akun demo

Dipakai backend in-memory (`USE_DUMMY=true`) dan `supabase/seed.sql`. Semua akun memakai sandi `rapatin-demo` HANYA di lokal/CI/in-memory. Di cloud sandi berasal dari env `ADMIN_PW`/`DEMO_PW` saat reseed (`scripts/reseed_remote.sh`); UUID akun acak per seed.

| Peran | Email | Catatan |
|---|---|---|
| Admin | `admin@rapatin.id` | dashboard web (`lib/main_admin.dart`) |
| Mitra | `mitra1@rapatin.id` … `mitra4@rapatin.id` | masing-masing punya tempat terverifikasi |
| Mitra | `mitra5@rapatin.id` | tempat masih menunggu verifikasi |
| Penyewa | `penyewa1@rapatin.id` … `penyewa4@rapatin.id` | booking di berbagai status |

Seed memuat 20 booking yang mencakup sepuluh status (menunggu konfirmasi, menunggu pembayaran, menunggu verifikasi, dibayar sebagian, lunas, selesai, tidak datang, dibatalkan, ditolak, kedaluwarsa), beserta pembayaran, payout, dan pembatalan/refund; empat sengketa (satu masih terbuka, tiga sudah diputuskan: peringatan, ganti rugi, refund sebagian) dengan dua peringatan penyewa dan dua penalti mitra; satu permintaan ubah jadwal; dua ulasan; notifikasi awal; dan percakapan bantuan (hanya ada di backend in-memory). Setiap baris punya induk dan alasan; keterkaitannya dijaga `test/data/seed_integrity_test.dart`. Seluruh UUID diacak saat `seed.sql` dijalankan. QRIS contoh terpasang; untuk menguji kondisi "QRIS belum tersedia", hapus QRIS di **Pengaturan pembayaran** admin.

Data dibangkitkan dari satu sumber, `lib/data/dummy/seed_data.dart`. Setelah mengubahnya jalankan `flutter test tool/gen_seed.dart` supaya `supabase/seed.sql` ikut mutakhir (CI dan `test/seed_sql_test.dart` memeriksanya).

## Akun uji otomatis (live test)

Khusus `test/live/live_e2e_test.dart` terhadap produksi; jangan dipakai manual.

| Akun | Peran | Data |
|---|---|---|
| `livetest.penyewa@rapatin.id` | penyewa | organisasi "LIVE-TEST Organisasi" |
| `livetest.mitra@rapatin.id` | mitra | "LIVE-TEST Venue" (ruang "Uji A" 2–20 orang, "Uji B" 2–12 orang) |

Sandi tidak disimpan di repo; berikan lewat `--dart-define=LIVETEST_PW=...`.
