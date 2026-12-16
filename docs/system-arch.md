# Arsitektur sistem

Diagram ini menggambarkan arsitektur produksi: repository Supabase (`lib/data/supabase/`) dengan RPC dan `pg_cron` di database. Backend in-memory (`lib/data/dummy/`) meniru perilaku yang sama untuk demo dan test.

```mermaid
flowchart TB
    subgraph Clients["Klien Flutter (web lebih dulu, native menyusul)"]
        APP["Aplikasi Penyewa & Mitra<br/>(Navigator bernama, frame HP ±430 px di web)"]
        ADM["Dashboard Admin<br/>(Flutter web, noindex)"]
    end

    subgraph App["Lapisan aplikasi (satu kode)"]
        VM["ViewModel (ChangeNotifier)"]
        REPO["Repository (interface)<br/>lib/data/repositories"]
        RULES["Aturan murni<br/>lib/core/policy · lib/core/qris"]
        VM --> REPO
        VM --> RULES
    end

    subgraph Impl["Implementasi repository"]
        MEM["In-memory backend (USE_DUMMY)<br/>RPC + cron tiruan"]
        SB["Supabase<br/>supabase_flutter"]
    end

    subgraph Supabase["Supabase"]
        AUTH["Auth (JWT, peran di profiles)"]
        DB[("Postgres + RLS<br/>RPC security definer, exclusion constraint")]
        CRON["pg_cron run_scheduled_jobs() tiap menit"]
        RT["Realtime: bookings, notifications, payments, payouts, disputes, renter_warnings, cancellations, reschedule_requests, support_*"]
        ST[("Storage: venue-assets (publik)<br/>payment-proofs, dispute-evidence, payout-proofs (privat)")]
        DB --- CRON
        DB --- RT
    end

    APP --> VM
    ADM --> VM
    REPO --> MEM
    REPO -. "produksi" .-> SB
    SB --> AUTH
    SB --> DB
    SB --> ST

    EXT["QRIS dinamis per booking<br/>(statis admin → tag 01=12, tag 54, CRC16)"]
    APP -. "bayar" .-> EXT
```

QRIS dan rekening tujuan **dikunci per transaksi**: versi QRIS (`qris_versions`) dicatat di booking/ganti rugi, rekening mitra di payout/ganti rugi, rekening refund diisi sekali. Penggantian hanya berlaku untuk transaksi berikutnya; koreksi hanya lewat admin dengan bukti thread Bantuan. Rinci: `docs/booking-rules.md` bagian "Penguncian per transaksi".

Prinsip:

- Semua perubahan uang dan status lewat RPC (`supabase/migrations/…03_rpc_booking.sql`, `…04_rpc_admin.sql`); tabel tidak bisa ditulis langsung oleh klien.
- Satu sumber aturan: `docs/booking-rules.md` ↔ `BookingPolicy` (Dart) ↔ `platform_settings` (SQL).
- Notifikasi: tabel `notifications` + Realtime; pengingat lewat `pg_cron`. Detail di `docs/notifications.md`.
- Gambar lama (`gambar_system_arch.png`) menggambarkan rancangan awal dan sudah usang.

## Layar laporan, sengketa, dan peringatan per peran

| Peran | Layar | Sumber data |
|---|---|---|
| Penyewa | Profil → "Peringatan akun" (daftar + detail yang bisa diketuk: alasan, booking, laporan mitra, ganti rugi) | `renter_warnings` (RLS: milik sendiri), `Live` memuat ulang lewat sinyal booking |
| Mitra | Profil → "Laporan & sengketa" (laporan milik mitra + sengketa penyewa, status dan detail) | `disputes` via `bookings.disputes`; status dihitung `statusLaporanMitra` dari `partnerDeadline` |
| Penyewa & mitra | Semua layar laporan (detail booking, detail peringatan, detail laporan mitra) memakai `KartuLaporan` + `GaleriBukti` (`lib/widgets/`): isi laporan dan foto pelapor, lalu tanggapan lawan dan fotonya. Foto privat diunduh dengan sesi pengguna; RLS Storage mengizinkan pihak lawan di booking yang sama membaca bukti (`dispute_evidence_read`). Tombol "Tanggapi" hanya tampil sebelum tenggat 24 jam, di kedua peran | `disputes.evidence_paths` / `partner_evidence_paths` / `renter_evidence_paths` |
| Mitra | Beranda: kartu "Laporan & sengketa" (perlu ditanggapi / menunggu hasil / ganti rugi belum lunas), menu profil menampilkan jumlah yang perlu ditanggapi | `RingkasanLaporanMitra` (`mitra_laporan_saya_screen.dart`) |
| Mitra | Profil → "Penalti akun" (daftar + detail yang bisa diketuk, sisa sebelum ditandai) | `partner_penalties` (RLS: milik sendiri) lewat `myPenalties()`; rincian dari `rincianPenalti` (`lib/core/rincian_penalti.dart`) |
| Admin | Beranda: tile "Sengketa terbuka", "Bukti ganti rugi menunggu", "Ganti rugi menunggak" (ikut hitungan tugas); Sengketa → tab "Perlu tindakan" = terbuka + bukti ganti rugi menunggu + menunggak (badge sidebar sama) | `AdminStore.sengketaPerluTindakan` |
| Admin | Pengguna → filter "Penyewa bermasalah" dan "Mitra bermasalah", pill "Bermasalah", tombol "Peringatan (N)" / "Penalti (N)" (hanya N > 0) membuka riwayat; Sengketa → keputusan, ganti rugi, petunjuk refund | `AdminSnapshot.renterWarnings`, `partnerPenalties`, `disputes` |

Realtime: `renter_warnings` dan `partner_penalties` ada di publication `supabase_realtime`; keduanya memicu sinyal `BookingRepository.changes`.
