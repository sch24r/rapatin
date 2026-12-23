/// Angka aturan booking. Sumber kebenaran: `docs/booking-rules.md`.
/// Nilai yang sama ada di tabel `platform_settings` (SQL); ubah bersamaan.
abstract final class BookingPolicy {
  // Biaya
  static const serviceFee = 3000;
  static const partnerFee = 20000;

  /// Sewa ruang per jam dan gross booking minimal. Biaya mitra pada payout
  /// dibatasi sebesar gross, jadi payout tak pernah negatif.
  static const minRoomRate = 20000;

  /// Harga minimal setelah voucher. Di atas kode unik (maks 999), supaya
  /// total transfer selalu lebih besar dari biaya layanan dan refund tak nol.
  static const minAfterVoucher = 1000;

  /// Minimum order per orang yang boleh ditetapkan mitra pada sebuah ruang.
  static const minOrderPerPerson = 10000;

  // Slot
  static const slotMinutes = 30;
  static const cleaningBufferMinutes = 30;
  static const minDurationMinutes = 60;
  static const minLeadMinutes = 180;

  // Respons mitra (menit jam buka)
  static const partnerResponseBusinessMinutes = 60;
  static const partnerResponseReminderMinutes = 50;

  // Pembayaran
  static const paymentWindowMinutes = 120;
  static const paymentWindowSameDayMinutes = 30;
  static const paymentReminderBeforeMinutes = 15;
  static const reuploadWindowMinutes = 30;

  /// Batas pelunasan setelah admin menetapkan nominal sebagian.
  static const settleWindowHours = 24;
  static const maxReuploads = 2;

  // Verifikasi admin
  static const adminVerifyTargetMinutes = 30;
  static const adminOpenMinute = 8 * 60;
  static const adminCloseMinute = 20 * 60;
  static const adminHoursLabel = '08.00–20.00 WIB';

  // Pembatalan
  static const cancelDeadlineHours = 24;
  static const refundSlaHours = 48;

  // Reschedule
  static const maxReschedules = 1;

  // Hari-H
  static const checkInOpensBeforeMinutes = 30;
  static const noShowToleranceMinutes = 30;
  static const renterReminderHours = 24;
  static const partnerReminderHours = 2;

  // Sengketa
  static const disputeWindowAfterEndHours = 24;
  static const disputeMinPhotos = 1;
  static const disputeMaxPhotos = 5;
  static const disputePartnerRespondHours = 24;

  /// Ganti rugi: tenggat bayar sejak keputusan, plafon permintaan mitra,
  /// dan jumlah peringatan yang menandai penyewa bermasalah.
  static const damagesPayDays = 3;
  static const maxDamages = 5000000;
  static const renterWarningLimit = 3;
  static const disputeAdminDecideHours = 48;
  static const penaltyWarningCount = 3;

  // Payout
  static const payoutReadyAfterEndHours = 24;
  static const payoutAdminSlaHours = 24;

  /// Teks aturan untuk UI (satu sumber; dipakai venue, checkout, FAQ, kebijakan).
  static const copy = _Copy();
}

class _Copy {
  const _Copy();

  String get cancelPolicy =>
      'Batal gratis sebelum lunas. Setelah lunas, bisa dibatalkan paling lambat '
      'H-1 (${BookingPolicy.cancelDeadlineHours} jam) sebelum acara; sebelum itu bisa kapan saja. '
      'Dana kembali penuh kecuali biaya layanan Rp3.000.';

  String get refundPolicy =>
      'Refund ditransfer admin paling lambat '
      '${BookingPolicy.refundSlaHours ~/ 24} hari ke rekening atas nama yang kamu isi.';

  String get lateCancelPolicy =>
      'Lewat batas pembatalan (H-1), dana tidak dikembalikan dan menjadi hak mitra.';

  String get partnerCancelPolicy =>
      'Jika mitra membatalkan sepihak atau terjadi force majeure, kamu menerima refund 100%.';

  String get noRefundWarning =>
      'Acara kurang dari 1 hari lagi: setelah lunas booking ini tidak bisa direfund.';

  String get reschedulePolicy =>
      'Ubah jadwal maksimal 1 kali sebelum batas pembatalan, ruang & durasi sama, '
      'dan harus disetujui mitra.';

  String get disputePolicy =>
      'Tombol "Laporkan Masalah" aktif sejak acara mulai sampai 24 jam setelah selesai, '
      'wajib melampirkan foto.';

  String get payoutPolicy =>
      'Dana cair ke mitra H+1 setelah acara selesai jika tidak ada laporan masalah, '
      'ditransfer admin paling lambat ${BookingPolicy.payoutAdminSlaHours} jam kemudian.';

  String get noShowPolicy =>
      'Toleransi keterlambatan ${BookingPolicy.noShowToleranceMinutes} menit. '
      'Lewat tanpa kabar dianggap tidak datang dan dana tidak dikembalikan.';

  String get paymentWindowPolicy =>
      'Bayar dalam ${BookingPolicy.paymentWindowMinutes ~/ 60} jam setelah diterima mitra '
      '(${BookingPolicy.paymentWindowSameDayMinutes} menit jika acara hari yang sama).';
}
