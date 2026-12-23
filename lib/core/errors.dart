import 'dart:async';

import 'policy/booking_policy.dart';

/// Pelanggaran aturan bisnis. [code] sama dengan pesan `raise exception` di
/// RPC SQL, supaya UI bisa memetakan galat dari backend dummy dan Supabase.
class RuleViolation implements Exception {
  const RuleViolation(this.code, this.message);

  /// Penolakan karena booking berjalan; [kode] = kode booking (mis. `RPT-0427, RPT-0430`).
  factory RuleViolation.withBookings(String code, String kode) =>
      RuleViolation(code, '${ruleMessages[code] ?? _generik} Booking: $kode.');

  /// Bentuk dari kode saja; pesan diambil dari [ruleMessages].
  factory RuleViolation.code(String code) =>
      RuleViolation(code, ruleMessages[code] ?? _generik);

  final String code;
  final String message;
  @override
  String toString() => message;
}

const _generik = 'Terjadi kesalahan. Coba lagi.';

/// Galat jaringan/sesi yang tidak berasal dari aturan bisnis.
class ConnectionFailure implements Exception {
  const ConnectionFailure([
    this.message = 'Tidak ada koneksi. Periksa jaringanmu lalu coba lagi.',
  ]);
  final String message;
  @override
  String toString() => message;
}

/// Pesan Indonesia untuk setiap kode yang bisa dilempar RPC SQL
/// (`raise exception '<kode>'`) atau backend dummy. Satu sumber supaya pesan
/// sama di kedua backend.
final Map<String, String> ruleMessages = {
  'already_checked_in': 'Booking ini sudah check-in.',
  'already_processed': 'Pembayaran ini sudah diproses.',
  'body_required': 'Tulis pesan.',
  'booking_not_found': 'Booking tidak ditemukan.',
  'below_minimum': 'Total sewa setelah diskon di bawah Rp20.000. Pilih durasi lebih lama atau ruang lain.',
  'capacity': 'Jumlah orang tidak sesuai kapasitas ruang.',
  'description_required': 'Jelaskan masalahnya (min. 10 karakter).',
  'dispute_exists': 'Kamu sudah melapor untuk booking ini.',
  'dispute_window':
      'Laporan hanya bisa dibuat sejak acara mulai sampai '
      '${BookingPolicy.disputeWindowAfterEndHours} jam setelah selesai.',
  'duplicate_proof': 'Bukti ini sudah dipakai untuk pembayaran lain.',
  'evidence_required':
      'Lampirkan ${BookingPolicy.disputeMinPhotos}–${BookingPolicy.disputeMaxPhotos} foto bukti.',
  'forbidden': 'Aksi ini tidak diizinkan untuk akunmu.',
  'invalid_amount': 'Nominal tidak valid.',
  'invalid_outcome': 'Keputusan tidak sesuai jenis laporan.',
  'invalid_range': 'Jam mulai dan selesai tidak valid.',
  'invalid_status': 'Booking ini sudah diproses.',
  'no_business_hours': 'Jam buka tempat belum diatur.',
  'not_found': 'Data tidak ditemukan.',
  'nothing_to_pay': 'Tidak ada pencairan yang siap.',
  'outside_hours': 'Di luar jam buka kafe.',
  'payment_expired': 'Batas waktu pembayaran sudah lewat.',
  'payment_not_found': 'Pembayaran tidak ditemukan.',
  'payout_account_invalid':
      'Lengkapi bank, nomor rekening, dan nama pemilik rekening.',
  'proof_required': 'Unggah bukti transfer.',
  'qris_length': 'Teks QRIS tidak valid (panjang tidak sesuai).',
  'qris_truncated': 'Teks QRIS terpotong. Salin ulang secara utuh.',
  'qris_unavailable': 'QRIS belum tersedia. Coba lagi nanti.',
  'reason_required': 'Pilih atau tulis alasan.',
  'reference_required': 'Isi nomor referensi transfer.',
  'refund_account_required':
      'Lengkapi bank, nomor, dan nama pemilik rekening refund.',
  'refund_account_locked': 'Rekening refund sudah diisi dan tidak bisa diubah. Hubungi Bantuan bila salah.',
  'partner_no_account':
      'Mitra belum mengisi rekening pencairan, jadi belum bisa dipakai.',
  'recipient_account_invalid':
      'Isi bank, nomor rekening (min. 8 angka), dan nama pemilik rekening.',
  'invalid_kind': 'Jenis rekening tidak dikenal.',
  'correction_evidence_required': 'Pilih chat Bantuan milik pemilik yang berisi pesannya sesudah transaksi ini.',
  'reschedule_closed': 'Batas ubah jadwal sudah lewat.',
  'reschedule_limit': 'Jadwal ulang hanya boleh 1 kali.',
  'reschedule_pending': 'Masih ada permintaan yang menunggu.',
  'response_expired': 'Batas respons sudah lewat.',
  'min_rate': 'Sewa per jam minimal Rp20.000.',
  'min_order': 'Minimum order per orang minimal Rp10.000.',
  'role_immutable': 'Peran akun tidak bisa diubah.',
  'room_not_found': 'Ruang tidak ditemukan.',
  'room_unavailable': 'Ruang ini sedang tidak tersedia.',
  'rules_not_accepted': 'Setujui aturan kafe terlebih dahulu.',
  'sender_bank_required': 'Pilih bank atau e-wallet pengirim.',
  'sender_name_required': 'Isi nama pemilik rekening pengirim.',
  'slot_has_booking': 'Ada booking pada jam ini, jadi tidak bisa diblokir.',
  'slot_taken': 'Slot ini sudah dipesan. Pilih jam lain.',
  'too_early':
      'Check-in dibuka ${BookingPolicy.checkInOpensBeforeMinutes} menit sebelum acara.',
  'too_late': 'Acara sudah berakhir.',
  'unique_code_exhausted': 'Sedang ramai. Coba lagi beberapa saat lagi.',
  'venue_not_found': 'Tempat tidak ditemukan.',
  'voucher_claimed': 'Kamu sudah mengklaim voucher ini.',
  'voucher_code_taken': 'Kode voucher sudah dipakai.',
  'voucher_expired': 'Masa berlaku voucher sudah habis.',
  'voucher_inactive': 'Voucher sedang tidak aktif.',
  'voucher_invalid': 'Isian voucher tidak valid.',
  'voucher_name_taken': 'Nama voucher sudah dipakai.',
  'voucher_new_users_only': 'Voucher ini khusus pengguna baru.',
  'voucher_min_spend': 'Belanja belum mencapai minimum voucher ini.',
  'voucher_no_discount': 'Voucher ini tidak memotong harga booking.',
  'voucher_quota_full': 'Kuota voucher sudah habis.',
  'voucher_too_large':
      'Potongan voucher terlalu besar untuk harga booking ini.',
  'voucher_not_found': 'Kode voucher tidak ditemukan.',
  'voucher_not_started': 'Voucher belum mulai berlaku.',
  'voucher_promo_conflict':
      'Voucher tidak bisa digabung dengan diskon jam sepi.',
  'voucher_used': 'Voucher ini sudah dipakai.',
  // Kode buatan adapter (bukan dari `raise exception`).
  'in_use':
      'Data ini masih dipakai (mis. punya booking), jadi tidak bisa dihapus.',
  'duplicate': 'Data yang sama sudah ada.',
  'already_rated': 'Kamu sudah memberi rating untuk booking ini.',
  'invalid_rating': 'Pilih 1–5 bintang.',
  'rating_not_found': 'Ulasan tidak ditemukan.',
  'reply_too_long': 'Balasan maksimal 500 karakter.',
  'not_completed': 'Rating hanya untuk booking yang sudah selesai.',
  'venue_suspended': 'Tempat ini disuspend admin. Hubungi admin Rapatin untuk membukanya kembali.',
  'venue_not_archived': 'Tempat ini sedang tidak ditutup.',
  'wrong_role': 'Peran akun tidak cocok dengan layar masuk ini.',
  'account_suspended': 'Akunmu disuspend. Hubungi admin Rapatin.',
  'cannot_suspend_admin': 'Akun admin tidak bisa disuspend.',
  'org_in_use': 'Organisasi ini masih punya booking berjalan.',
  'room_in_use': 'Ruang ini masih punya booking berjalan atau mendatang.',
  'venue_in_use': 'Tempat ini masih punya booking berjalan atau mendatang.',
  'account_in_use': 'Akun tidak bisa dihapus selagi ada booking berjalan atau dana belum cair.',
  'invalid_credentials': 'Email atau kata sandi salah.',
  'email_taken': 'Email sudah terdaftar.',
  'weak_password': 'Kata sandi terlalu lemah (minimal 8 karakter).',
  'invalid_email': 'Format email belum benar.',
  'unauthenticated': 'Silakan masuk.',
  'email_confirmation_required': 'Cek emailmu untuk konfirmasi, lalu masuk.',
  'session_expired': 'Sesi berakhir. Silakan masuk lagi.',
  'link_expired': 'Tautan sudah dipakai atau kedaluwarsa.',
  'link_other_device': 'Tautan dibuka di browser atau perangkat yang berbeda dari tempat kamu memintanya.',
  'same_password': 'Kata sandi baru harus berbeda dari yang lama.',
  'rate_limited':
      'Terlalu sering meminta email. Tunggu beberapa saat lalu coba lagi.',
  'invalid_file': 'Berkas tidak diizinkan (JPG/PNG/WebP, maks. 5 MB).',
};

/// Petakan galat backend ke [RuleViolation] / [ConnectionFailure] / aslinya.
///
/// Dipakai repository Supabase supaya UI tidak tahu soal Postgres:
/// - [message] = teks `raise exception` (`PostgrestException.message`),
///   dicocokkan ke [ruleMessages] (kata utuh, bukan potongan kata lain);
/// - [sqlState] = kode SQLSTATE/PostgREST (`PostgrestException.code`):
///   `23503` (FK) → `in_use`, `23505` (unik) → `duplicate`,
///   `42501`/`PGRST301` → izin/sesi.
Object mapBackendError({String? message, String? sqlState, Object? cause}) {
  final m = (message ?? '').trim();
  if (ruleMessages.containsKey(m)) return RuleViolation.code(m);
  for (final code in ruleMessages.keys) {
    if (RegExp('(^|[^a-z_])${RegExp.escape(code)}([^a-z_]|\$)').hasMatch(m)) {
      // `venue_in_use: RPT-0427, RPT-0430` → sebut booking yang menghalangi.
      final rinci = RegExp('${RegExp.escape(code)}: (RPT-[0-9A-Za-z, -]+)')
          .firstMatch(m);
      return rinci == null
          ? RuleViolation.code(code)
          : RuleViolation.withBookings(code, rinci.group(1)!.trim());
    }
  }
  switch (sqlState) {
    case '23503':
      return RuleViolation.code('in_use');
    case '23505':
      return RuleViolation.code('duplicate');
    case '42501':
      return RuleViolation.code('forbidden');
    case 'PGRST301':
    case 'PGRST303':
      return RuleViolation.code('session_expired');
  }
  if (cause is TimeoutException) return const ConnectionFailure();
  return cause ?? RuleViolation('unknown', _generik);
}

/// Pesan galat ramah untuk UI.
String errorMessage(Object e) => switch (e) {
  RuleViolation(:final message) => message,
  ConnectionFailure(:final message) => message,
  TimeoutException() => const ConnectionFailure().message,
  _ => _generik,
};
