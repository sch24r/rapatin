# Matriks notifikasi

Sumber kebenaran: tabel `notifications` (`type`, `recipient_id`, `booking_id`, `data`, `read_at`). Web dan native membaca tabel yang sama (Realtime). Tahap pertama: in-app (web + native). Tahap native menambah jadwal lokal; push FCM di luar scope.

| `type` | Penerima | Pemicu | Tap membuka |
|---|---|---|---|
| `booking_requested` | mitra | penyewa membuat booking (batas respons 60 mnt jam buka) | detail booking mitra |
| `response_reminder` | mitra | menit ke-50 belum direspons | detail booking mitra |
| `booking_accepted` | penyewa | mitra menerima (batas bayar) | pembayaran |
| `booking_rejected` | penyewa | mitra menolak (alasan) | detail booking |
| `booking_expired_no_response` | penyewa, mitra | mitra diam | detail booking |
| `payment_reminder` | penyewa | sisa 15 menit batas bayar | pembayaran |
| `payment_expired` | penyewa, mitra | batas bayar lewat / unggah ulang habis | detail booking |
| `proof_received` | penyewa | bukti terkirim, antre verifikasi | detail booking |
| `proof_rejected` | penyewa | admin menolak bukti (sisa unggah ulang) | pembayaran |
| `booking_paid` | penyewa, mitra | admin memverifikasi; kontak kafe terbuka | detail booking |
| `reschedule_requested` | mitra | penyewa minta ubah jadwal | detail booking mitra |
| `reschedule_approved` / `reschedule_rejected` / `reschedule_lapsed` | penyewa | keputusan mitra atau lewat waktu | detail booking |
| `booking_cancelled_by_renter` | mitra | penyewa batal | detail booking mitra |
| `booking_cancelled_by_partner` | penyewa | mitra batal (refund 100%) | detail booking |
| `booking_cancelled_force_majeure` | penyewa, mitra | admin force majeure | detail booking |
| `refund_processing` / `refund_done` | penyewa | refund diajukan / ditransfer | detail booking |
| `event_reminder_renter` | penyewa | H-1 (24 jam sebelum mulai) | detail booking |
| `event_reminder_partner` | mitra | 2 jam sebelum mulai (pasang tanda Reserved) | detail booking mitra |
| `event_started` | penyewa | mulai acara; tombol "Laporkan Masalah" aktif | detail booking |
| `no_show` | penyewa, mitra | toleransi 30 mnt lewat tanpa check-in | detail booking |
| `dispute_opened` | mitra (laporan penyewa), penyewa (laporan mitra), admin | laporan masuk (mitra 24 jam menanggapi) | sengketa |
| `dispute_resolved` | pelapor, pihak lain | admin memutuskan | sengketa |
| `payment_partial` | penyewa | admin menerima nominal sebagian / mengoreksi nominal | detail booking |
| `topup_issued` | penyewa | admin menerbitkan QRIS untuk sisa tagihan | pembayaran |
| `dispute_responded` | admin | pihak lawan menanggapi sengketa | sengketa |
| `dispute_overdue` | admin | tenggat tanggapan 24 jam lewat tanpa tanggapan | sengketa |
| `refund_account_needed` | penyewa | admin menyetujui refund sengketa; isi rekening tujuan | detail booking |
| `renter_warning` | penyewa | peringatan dicatat (laporan mitra terbukti / ganti rugi menunggak) | detail booking |
| `damage_claim` | penyewa, mitra, admin | ganti rugi diputuskan / dibayar / diteruskan / dibebaskan / menunggak; bukti masuk (admin) | detail booking |
| `payout_ready` / `payout_paid` | mitra | dana siap / ditransfer | pendapatan |
| `venue_approved` / `venue_rejected` | mitra | verifikasi tempat | tempat |
| `partner_penalty` | mitra | penalti dicatat | akun |
| `rating_request` | penyewa | setelah selesai | rating |

Admin tidak memakai tabel ini: badge sidebar (bukti, sengketa, refund, payout, tempat, chat) dan SLA pill sudah dihitung dari antrian.

Hanya native (tahap F9): jadwal lokal `flutter_local_notifications` + `timezone` untuk `event_reminder_*` dari data booking yang sudah disinkronkan; notifikasi sistem Android saat app di latar belakang.
