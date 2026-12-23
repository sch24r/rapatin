# Aturan booking Rapatin

Sumber kebenaran aturan bisnis. Angka ada di `lib/core/policy/booking_policy.dart` dan `platform_settings` (SQL); ubah di ketiga tempat ini bersamaan.

## Aturan

Zona waktu semua aturan: Asia/Jakarta; semua waktu disimpan `timestamptz` (`starts_at`, `ends_at`).

| Aturan | Nilai |
|---|---|
| Lead time minimum | Booking harus mulai ≥ 3 jam dari sekarang (agar respons 60 mnt + bayar 30 mnt masuk akal). |
| Harga ruang minimum | Sewa per jam minimal Rp20.000 (`platform_settings.min_room_rate`, `BookingPolicy.minRoomRate`) dan minimum order per orang minimal Rp10.000 (`platform_settings.min_order_per_person`, `BookingPolicy.minOrderPerPerson`, error `min_order`). Fee mitra pada payout dibatasi sebesar gross, jadi payout tak pernah negatif. Ditegakkan trigger `rooms_guard_rate` (ruang baru/tarif diubah) dan `bookings_guard_gross` (gross setelah diskon < Rp20.000 ditolak `below_minimum`). Ruang lama tidak diubah. |
| Slot | Mulai/selesai kelipatan 30 menit; durasi min 1 jam, maks `rooms.max_duration_hours`; harga = tarif/jam × durasi; jeda 30 menit antar booking per ruang (`booking_range`/`slot_taken`; konstanta tetap 30 menit, `cleaning_buffer_minutes` hanya informatif). `room_busy_slots` mengembalikan booking aktif, blok sekali, dan blok mingguan (diurai per tanggal, WIB). |
| Respons mitra | 60 menit **jam buka kafe** (`business_deadline`); di luar jam buka/hari libur tidak dihitung, lanjut saat buka. Lewat/ diam → `expired` + notifikasi. Tolak wajib alasan enum `full` / `closed` / `event`. Pengingat ke mitra di menit ke-50. |
| Diterima mitra | `awaiting_payment`, slot dikunci (dijaga `slot_taken` di dalam RPC), kode unik 3 digit dibuat (mengurangi total; unik per nilai dasar `room_fee + min_order − diskon + service_fee` di antara booking `awaiting_payment`/`awaiting_verification` lewat partial unique index `bookings_unique_code_idx`). Kode booking `RPT-` + 4 digit (unik). |
| Batas bayar | 120 menit sejak diterima; **30 menit** bila acara jatuh di hari yang sama dengan booking dibuat; tak melebihi `starts_at`. Lewat → `expired`, slot dibuka. |
| Bukti dikirim | `awaiting_verification`; sisa waktu bayar dibekukan (`payment_paused_remaining`). Target verifikasi admin 30 menit pada jam kerja admin 08.00–20.00 WIB (ditampilkan ke penyewa). |
| Bukti bermasalah | Admin tolak → jendela unggah ulang 30 menit; maks 2 unggah ulang (kegagalan ke-3 → `expired`). Duplikat bukti ditolak otomatis lewat `proof_hash` SHA-256 unik pada pembayaran tidak ditolak (1 struk tak bisa dipakai 2 booking). |
| Lunas | `paid`: keluar Kode Booking + kuitansi; **kontak kafe terbuka** (`venue_contacts`, RLS hanya mitra pemilik, admin, penyewa dengan booking `paid`+). Sebelum lunas kontak tak pernah dikirim ke klien. |
| Pembatalan penyewa | Sebelum lunas (`pending_confirmation`/`awaiting_*`): bebas, tanpa biaya, slot dibuka. Setelah lunas: batas batal = `starts_at − 24 jam`. Sebelum batas → refund = `total_amount − service_fee` (Rp3.000 tak kembali; ditulis jelas di venue, checkout, detail), ke rekening atas nama sama, selesai ≤ 48 jam. Setelah batas → dana hangus (hak mitra). Booking yang dilunasi setelah batas → tak bisa refund (peringatan di checkout bila acara < 48 jam). **Menggantikan** rumus lama `min(lunas+48j, mulai−24j)`. |
| Mitra batal sepihak (setelah lunas, sebelum mulai) | Refund 100% `total_amount`; payout `cancelled`; Rapatin tak menarik fee; baris `partner_penalties` (alasan `partner_cancel`). Mitra batal sebelum lunas: tanpa uang, tanpa penalti. |
| Force majeure | Aksi admin (per booking atau massal per tempat+tanggal): refund 100%, tanpa penalti, alasan wajib. |
| Reschedule | Maks 1× per booking; hanya saat `paid` dan sebelum batas batal jadwal lama; ruang & durasi sama, slot tujuan harus kosong (+jeda); mitra setuju dalam 60 mnt jam buka (diam/tolak → jadwal lama tetap, kuota 1× tidak terpakai); setelah disetujui batas batal = `starts_at` baru − `cancel_deadline_hours` (24 jam). Tabel `reschedule_requests`; pindah slot atomik di RPC. |
| Check-in | Mitra/kasir input kode booking → `checked_in_at` (RPC `check_in_booking`). Boleh dari 30 menit sebelum mulai. |
| No-show | Toleransi 30 menit sejak `starts_at`; tanpa check-in → `no_show` (pg_cron), dana hangus ke mitra, notifikasi kedua pihak. |
| Selesai | pg_cron: `completed` saat `ends_at` lewat **dan** sudah check-in; tanpa check-in lewat toleransi → `no_show`. Setelah `completed` penyewa bisa memberi rating (`rate_booking`, sekali per booking). |
| Sengketa | Tombol "Laporkan Masalah" aktif dari `starts_at` s/d `ends_at + 24 jam`; wajib 1–5 foto (bucket `dispute-evidence`); 1 sengketa per booking per pelapor. **Penyewa** → dana mitra ditahan, mitra diberi 24 jam menanggapi (teks + foto), admin memutuskan ≤ 48 jam sejak laporan (diam → keputusan dari bukti penyewa). Hasil: `release` (payout ke mitra) · `full_refund` (100% `total_amount`, payout batal) · `partial_refund` (nominal admin, diambil dari bagian bersih mitra: `payout_net = max(0, net − R)`, `R ≤ net`). Menang bagi penyewa → 1 penalti mitra (`dispute_upheld`); 3 penalti → peringatan di admin (tanpa suspend otomatis). **Mitra** yang melapor (mis. kerusakan) → dicatat, admin memberi `noted`/`warning`; tak ada uang bergerak. |
| Payout | Baris `payouts` dibuat saat lunas: `held` → `ready` pada `ends_at + 24 jam` bila tak ada sengketa terbuka (jendela sengketa berakhir di detik yang sama; RPC memeriksa) → `paid` oleh admin **≤ 24 jam sejak `ready`** → atau `cancelled`. Dengan sengketa `release`/`partial`: `ready` sejak keputusan. Fee mitra Rp20.000 flat. Snapshot rekening mitra disalin ke payout. |
| Pendapatan Rapatin | selesai/no-show/batal lewat batas: `service_fee + 20.000 − unique_code`; penyewa batal ≤ H-1: `service_fee`; mitra batal/force majeure/full refund: 0. |
| Pengingat | Mitra: 2 jam sebelum mulai (pasang tanda Reserved) + banner di dashboard. Penyewa: H-1 (mis. 24 jam sebelum). Baris `notifications` dari pg_cron. |
| Voucher | Kode dibuat admin (nominal, atau persen 1–99 dengan maksimum rupiah), untuk semua penyewa atau **pengguna baru** (belum punya acara `completed`; diperiksa saat klaim dan saat dipakai). Klaim 1× dan pakai 1× per penyewa per kode; booking yang gagal sebelum lunas (ditolak/kedaluwarsa/batal) mengembalikannya, yang sudah lunas tidak. Masa berlaku opsional (mulai–selesai), batas N hari sejak klaim opsional (≤ lama masa berlaku), plus saklar aktif. Tak bisa digabung diskon jam sepi. Voucher ditolak (tidak dipangkas) bila `room_fee + min_order − voucher` < Rp1.000. Minimum belanja dan kuota klaim opsional. **Ditanggung Rapatin**: payout mitra tetap, pendapatan Rapatin berkurang (bisa negatif); refund sebesar yang dibayar. |
| Transparansi | `venues.house_rules`, `price_includes_tax`, kebijakan min order (tak bisa diuangkan), larangan kafe — tampil di detail tempat dan checkout dengan centang persetujuan wajib. |
| Cron | Interval 1 menit; semua job idempoten dan menandai `admin_logs`/`notifications`. |

### Inventaris refund (hasil audit kode) dan resolusinya
- *Berlaku sekarang*: A1 refund = total − 3.000 (`admin_data.dart:96`, teks di 5 tempat) · A2 jendela `min(lunas+48j, mulai−24j)` · A3 SLA 48 jam · A4 refund selesai membatalkan payout · A5 hanya penyewa, hanya setelah lunas → **dipertahankan** (A1, A3, A4), **diganti** (A2 → H-1), diperluas (A5).
- *Baru*: bebas batal pra-lunas, mitra batal (100%), force majeure (100%), sengketa (release/full/partial), no-show & batal lewat batas (hangus), reschedule.
- *Konflik → resolusi*: C1 jangkar batas → H-1 dari `starts_at`; C2 potongan → Rp3.000 non-refundable; C3 "100%" → termasuk biaya layanan untuk mitra batal/force majeure/full refund; C4 SLA refund → 48 jam kalender (teks "1–3 hari kerja" **tidak dipakai**, ditulis "maks 2 hari"); C5 payout → H+1 siap, ≤24 jam transfer (usulan "C2" di kode ditutup); C6 reschedule → lihat tabel.
- Semua teks lama (`payment_screens:509`, `penyewa_shell:1228-1231`, `venue_screens:238`, FAQ `bantuan_screens:34-50`, `mitra_uang_screens:129`, `mitra_onboarding:283`, `laporan_pdf:211`) diganti dari **satu** sumber `BookingPolicy.copy`.

### Field rekening
| Peran | Konteks | Field |
|---|---|---|
| Penyewa | Kirim bukti bayar | `payments.sender_bank` (ada) + **`sender_account_name`** (baru, wajib) |
| Penyewa | Refund (form batal) | `cancellations.refund_bank`, `refund_account_number`, `refund_account_name` |
| Mitra | Pencairan | profil: `bank_name`, `bank_account_number`, `bank_account_name` (kini benar-benar tersimpan & tervalidasi); disalin snapshot ke `payouts.recipient_bank/_account_number/_account_name` |
| Admin | Transfer keluar (payout & refund) | `platform_settings.disbursement_bank` + `disbursement_account_name` (default); snapshot per transfer di `payouts.sent_from_bank/_account_name` dan `cancellations.sent_from_bank/_account_name` + `transfer_reference` |

## Penamaan Inggris
Tabel: `profiles, organizations, venues, venue_contacts, rooms, menu_items, promos, promo_rooms, slot_blocks, bookings, payments, cancellations, reschedule_requests, disputes, payouts, partner_penalties, ratings, notifications, support_threads, support_messages, admin_logs, payment_settings, platform_settings`.
Kolom contoh: `tanggal+jam → starts_at/ends_at`, `kode → code`, `kode_unik → unique_code`, `jumlah_orang → guest_count`, `sewa_ruang → room_fee`, `total_min_order → min_order_total`, `diskon → discount`, `biaya_layanan → service_fee`, `total_bayar → total_amount`, `batas_bayar → payment_deadline`, `bukti_url → proof_path`, `blokir_slot → slot_blocks`, `pencairan → payouts`, `pembatalan → cancellations`.
Enum booking: `pending_confirmation, awaiting_payment, awaiting_verification, paid, completed, rejected, expired, cancelled, no_show` (refund tetap di `cancellations.status`: `processing, done`; label "Refund diproses/selesai" diturunkan seperti `AdminStore.labelStatus`). Payment: `pending, valid, rejected`. Payout: `held, ready, paid, cancelled`. Dispute: `open, resolved` + `outcome` (`release, full_refund, partial_refund, noted, warning`). Dart: `fieldRename: snake`.

Transisi sah (state machine, satu tabel di `BookingRules.canTransition` dan dijaga RPC): `pending_confirmation → awaiting_payment | rejected | expired | cancelled` · `awaiting_payment → awaiting_verification | expired | cancelled` · `awaiting_verification → paid | awaiting_payment (bukti ditolak) | expired | cancelled` · `paid → completed | no_show | cancelled` · terminal: `rejected, expired, cancelled, completed, no_show`.


## Hapus = arsip (migrasi 09)
Riwayat tidak pernah dihapus: booking, pembayaran, pembatalan, pencairan, sengketa, rating, log admin, dan thread bantuan tetap utuh. "Hapus" di UI mengisi kolom arsip lewat RPC (kolom dilindungi trigger `protect_archive_columns`; hanya RPC yang boleh mengubahnya).

| Entitas | RPC | Guard |
|---|---|---|
| Organisasi | `archive_organization` | tolak `org_in_use` bila ada booking berjalan |
| Ruang | `archive_room` | tolak `room_in_use` bila ada booking berjalan/mendatang |
| Promo | `archive_promo` | — (booking lama tetap menyimpan diskon) |
| Menu | hapus langsung (`menu_items`) | booking menyimpan nilai, bukan FK |
| Tempat | mitra `archive_venue`, admin `archive_venue(reason)`; `reopen_venue` | tolak `venue_in_use`; yang disuspend admin hanya bisa dibuka admin |
| Pengguna | `delete_account` (sendiri), `set_user_suspended` (admin) | tolak `account_in_use` bila ada booking berjalan/dana belum cair; PII dianonimkan, `auth.users` dibanned |
| Notifikasi | `dismiss_notification`, `dismiss_all_notifications` | milik sendiri |
| Rekening pencairan | `set_payout_account` | berlaku untuk booking berikutnya; payout yang sudah ada tetap memakai rekening lama (terkunci). Rekening kosong ditolak (`partner_no_account`) saat booking dibuat, tempat disetujui, dan payout dibuat |

Data tempat (nama, alamat, dst.) yang sudah terverifikasi boleh diubah mitra tanpa verifikasi ulang; hanya kolom verifikasi/rating yang dikunci.

## Ulasan publik
- Satu ulasan per booking `completed` (`rate_booking`). Penyewa memilih `anonymous`: nama tampil apa adanya atau disamarkan `B*** S***` (`mask_name`, juga `maskNama` di Dart).
- Daftar publik hanya lewat RPC `venue_reviews(venue, limit, offset)`; penyamaran dilakukan di server sehingga nama asli ulasan anonim tak pernah sampai ke klien.
- Mitra pemilik tempat membalas lewat `reply_rating` (maks. 500 karakter, boleh diubah atau dikosongkan). Penyewa tidak bisa membalas; tabel `ratings` tidak punya policy UPDATE.

## Penguncian per transaksi
- **QRIS**: tiap booking dan tiap keputusan ganti rugi mengunci versi QRIS (`qris_versions`) saat dibuat. QRIS baru hanya untuk transaksi sesudahnya. Admin: batalkan per transaksi (`cancel_booking`), pindahkan per transaksi (`move_booking_qris`, `move_damages_qris`), batalkan massal (`cancel_bookings_by_qris`, hanya yang belum bayar sama sekali), pindahkan massal (`move_qris_bulk`). `awaiting_verification` tidak bisa dipindah.
- **Rekening mitra**: terkunci saat payout dibuat; ganti rugi memotret rekening mitra saat admin memutuskan `damages`.
- **Rekening refund**: diisi penyewa sekali (dialog konfirmasi), lalu `refund_account_locked`.
- **Koreksi admin** (`admin_correct_recipient`): tanpa batas jumlah, item belum final, wajib satu thread Bantuan milik pemilik yang memuat pesan pemilik sesudah item dibuat (`correction_evidence_required`). Dicatat di `recipient_corrections`, pemilik diberi notifikasi.

## Penerima pembayaran QRIS
Nama merchant (tag 59) dan NMID diekstrak dari QRIS statis admin (`set_qris` / `QrisCodec.info`) dan disimpan di `payment_settings`. Layar penyewa menampilkannya (`PaymentSettings.payeeName`) menggantikan teks tetap "QRIS Rapatin"; teks itu hanya cadangan saat QRIS belum dipasang.
| Favorit | tabel `venue_favorites` (RLS milik sendiri) | — |
| Force majeure massal | `force_majeure_bulk` | atomik; tolak `invalid_status` bila ada yang bukan `paid` |

Bantuan: `send_support_message` (buat thread bila `p_thread_id` null, set `needs_reply`, tandai terbaca) dan `mark_support_read`; insert langsung ke `support_*` ditutup. Membatalkan booking menolak pembayaran `pending`-nya (`reject_reason = 'Booking dibatalkan'`) supaya tak tertinggal di antrian verifikasi.

## Pembayaran bertahap
- Penyewa tidak mengisi nominal; admin menetapkan nominal masuk tiap bukti (`verify_payment(..., p_amount)`). Total valid ≥ `total_amount` → `paid`; kurang → `partially_paid` (batas lunas 24 jam, `settle_window_hours`).
- Admin menerbitkan QRIS sisa (`issue_topup_qris`); nominal salah dikoreksi lewat `correct_payment_amount`. Batas lewat → batal otomatis, refund `paid_amount − service_fee`.
- Penyewa bisa membatalkan booking `partially_paid` kapan saja (refund yang sama) atau membuka bantuan "Laporkan masalah pembayaran".
- Minimum harga/gross booking Rp20.000 (`platform_settings.min_room_rate`); fee mitra pada payout dibatasi sebesar gross.

## Rating
Rating & jumlah ulasan tempat dihitung trigger dari baris `ratings` yang tampil (tidak disembunyikan). Tanpa ulasan: 0 → UI "Baru".

## Sengketa
- Laporan penyewa: mitra punya 24 jam (`respond_by`) untuk satu tanggapan; cron menandai `respond_overdue` dan memberi tahu admin. Admin baru bisa memutuskan setelah ada tanggapan atau tenggat lewat. Keputusan final.
- Refund dari sengketa: penyewa diminta mengisi rekening (`refund_account_needed`), admin mentransfer lewat `complete_refund`.
- Laporan mitra: penyewa diberi tahu dan boleh menanggapi sekali dalam 24 jam. Hasil: `noted`, `warning` (tercatat di `renter_warnings`; 3 = penyewa bermasalah di admin), `damages`.
- Ganti rugi: nominal ≤ permintaan mitra; penyewa bayar via QRIS (bukti diverifikasi admin, boleh bertahap), tenggat 3 hari; admin meneruskan ke mitra tanpa fee (`forward_damages`) atau membebaskan (`waive_damages`). Lewat tenggat: +1 peringatan dan booking baru diblokir (`renter_blocked`) sampai lunas/dibebaskan. Bukti bayar yang sudah diunggah dan masih menunggu verifikasi admin **tidak** dihitung menunggak (`mark_overdue_disputes`); bila admin menolak bukti itu dan tenggat sudah lewat, tunggakan ditandai pada putaran cron berikutnya.
- Peringatan dihitung **per kasus**: keputusan `damages` mencatat `damages_ordered`, dan tenggat lewat tanpa lunas mencatat `damages_unpaid` pada sengketa yang sama. Keduanya tetap tersimpan sebagai riwayat, tetapi hanya dihitung satu kali menuju ambang 3 (`RenterWarningKasus.kasus`: sengketa berbeda dihitung terpisah). Penalti mitra (`partner_cancel`, `dispute_upheld`) dihitung per baris; 3 penalti = mitra bermasalah di admin, tanpa suspend otomatis.
