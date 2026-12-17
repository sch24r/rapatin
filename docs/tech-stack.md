# Tech stack Rapatin (terkoreksi)

Mobile: Flutter + MVVM feature-first (`provider`, `get_it`, `freezed`+`json_serializable`; penyewa/mitra dan admin memakai `go_router`). Admin: Flutter web. Backend: Supabase (Postgres+RLS+RPC+pg_cron+Realtime+Storage). Testing: `flutter_test`, `mocktail`, pgTAP.

## Koreksi terhadap dokumen stack awal
| Di dokumen stack | Keputusan |
|---|---|
| Admin React/Vite/TS, `database.types.ts`, TanStack, shadcn | Gugur; admin Flutter web (build statis ke Cloudflare Pages). |
| `supabase_typegen` | Tidak dipakai (bukan paket resmi). `freezed` + `json_serializable` dengan `fieldRename: snake`. |
| Tabel `time_slots` | Diganti: ketersediaan = `bookings` + `slot_blocks`, dijaga **exclusion constraint** (`btree_gist`, `tstzrange` + jeda 30 menit) dan RPC. `TimeSlot` di Dart hanya turunan. |
| Bucket `static-qris` publik | Dihapus. QRIS = 1 baris `payment_settings.qris_emv`. Bucket: `venue-assets` (publik); `payment-proofs`, `dispute-evidence`, `payout-proofs` (privat). |
| `flutter_local_notifications` untuk pengingat | Hanya jadwal lokal native; sumber kebenaran = tabel `notifications` + pg_cron. Tidak jalan di web. |
| `flutter_secure_storage` | Native saja (di web = localStorage, tidak lebih aman). |
| `gal`, `flutter_image_compress` | Native saja, dibungkus interface `ImageSaver`/`ImageProcessor` (web: unduh/`share_plus`, batas 5 MB). |
| Navigasi | Penyewa/mitra memakai `go_router` (`lib/app/router.dart`): URL path bersih, deep link & refresh aman di web, penjaga peran lewat `redirect` + `refreshListenable`. Admin sudah `go_router`. Dialog/bottom sheet tetap `Navigator`. |
| Hosting | Static web hosting (Vercel / Cloudflare Pages): admin (`_headers` noindex) & web penyewa/mitra. |

## Hanya native (F9, belum diimplementasi)
Dikerjakan setelah integrasi Supabase, masing-masing di balik interface supaya web tetap jalan:
- `ImageSaver` (simpan QR/kuitansi ke galeri, `gal`; web: unduh).
- `ImageProcessor` (kompres foto, `flutter_image_compress`; web: batas 5 MB).
- `LocalReminderScheduler` (`flutter_local_notifications` + `timezone` untuk `event_reminder_*`; web: no-op).
- `flutter_secure_storage` untuk sesi, dan deep link ke detail booking.
