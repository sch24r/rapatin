# Arsitektur sistem

Diagram ini menggambarkan target (setelah integrasi Supabase). Saat ini lapisan data memakai backend in-memory yang menirukan RPC dan `pg_cron` yang sama persis (`lib/data/dummy/`); integrasi Supabase hanya menambah implementasi repository.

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
        SB["Supabase (fase integrasi)<br/>supabase_flutter"]
    end

    subgraph Supabase["Supabase"]
        AUTH["Auth (JWT, peran di profiles)"]
        DB[("Postgres + RLS<br/>RPC security definer, exclusion constraint")]
        CRON["pg_cron run_scheduled_jobs() tiap menit"]
        RT["Realtime: bookings, notifications, payments, payouts, disputes, cancellations, reschedule_requests, support_*"]
        ST[("Storage: venue-assets (publik)<br/>payment-proofs, dispute-evidence, payout-proofs (privat)")]
        DB --- CRON
        DB --- RT
    end

    APP --> VM
    ADM --> VM
    REPO --> MEM
    REPO -. "nanti" .-> SB
    SB --> AUTH
    SB --> DB
    SB --> ST

    EXT["QRIS dinamis per booking<br/>(statis admin → tag 01=12, tag 54, CRC16)"]
    APP -. "bayar" .-> EXT
```

Prinsip:

- Semua perubahan uang dan status lewat RPC (`supabase/migrations/…03_rpc_booking.sql`, `…04_rpc_admin.sql`); tabel tidak bisa ditulis langsung oleh klien.
- Satu sumber aturan: `docs/booking-rules.md` ↔ `BookingPolicy` (Dart) ↔ `platform_settings` (SQL).
- Notifikasi: tabel `notifications` + Realtime; pengingat lewat `pg_cron`. Detail di `docs/notifications.md`.
- Gambar lama (`gambar_system_arch.png`) menggambarkan rancangan awal dan sudah usang.
