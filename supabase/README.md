# Supabase — paket skema Rapatin

Belum tersambung ke app (fase berikutnya). Isi paket ini sudah teruji di Postgres sekali pakai.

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
| `seed.sql` | **dibangkitkan** (`dart run tool/gen_seed.dart`); jangan diedit manual |
| `tests/database/*.sql` | pgTAP: alur RPC, matriks RLS, job & sengketa, QRIS & jam operasional |
| `local/support/` | tiruan skema `auth`/`storage` untuk Postgres biasa (hanya pengujian) |

## Menjalankan

```bash
./scripts/test_sql.sh              # Docker: migrasi + seed + pgTAP di Postgres sekali pakai
supabase link --project-ref <ref>  # lalu
supabase db push                   # kirim migrasi ke Supabase Cloud
```

`pg_cron` harus aktif (Dashboard → Database → Extensions) agar job terjadwal berjalan. Akun admin dibuat lewat seed atau dashboard dengan `app_metadata.role = 'admin'`.

Aturan bisnis: `docs/booking-rules.md`. Angka yang sama ada di `platform_settings` dan `lib/core/policy/booking_policy.dart`.
