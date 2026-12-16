/// Enum domain bersama (penyewa, mitra, admin). Nama nilai = nilai enum SQL
/// (snake_case) lewat [wire].
library;

import 'package:json_annotation/json_annotation.dart';

String _snake(String s) =>
    s.replaceAllMapped(RegExp(r'[A-Z]'), (m) => '_${m[0]!.toLowerCase()}');

/// Nilai yang dipakai di database untuk enum Dart ini.
extension EnumWire on Enum {
  String get wire => _snake(name);
}

T enumFromWire<T extends Enum>(List<T> values, String wire) =>
    values.firstWhere((v) => v.wire == wire);

@JsonEnum(fieldRename: FieldRename.snake)
enum UserRole { renter, partner, admin }

@JsonEnum(fieldRename: FieldRename.snake)
enum BookingStatus {
  pendingConfirmation('Menunggu konfirmasi'),
  awaitingPayment('Menunggu pembayaran'),
  awaitingVerification('Menunggu verifikasi'),
  partiallyPaid('Dibayar sebagian'),
  paid('Lunas'),
  completed('Selesai'),
  rejected('Ditolak'),
  expired('Kedaluwarsa'),
  cancelled('Dibatalkan'),
  noShow('Tidak datang');

  const BookingStatus(this.label);
  final String label;

  bool get isTerminal => switch (this) {
    rejected || expired || cancelled || completed || noShow => true,
    _ => false,
  };

  /// Slot ruang masih terkunci untuk booking ini.
  bool get holdsSlot => switch (this) {
    awaitingPayment || awaitingVerification || partiallyPaid || paid => true,
    _ => false,
  };
}

@JsonEnum(fieldRename: FieldRename.snake)
enum PaymentStatus { pending, valid, rejected }

@JsonEnum(fieldRename: FieldRename.snake)
enum RefundStatus { processing, done }

/// Siapa/apa yang menyebabkan pembatalan.
@JsonEnum(fieldRename: FieldRename.snake)
enum CancelledBy { renter, partner, admin }

@JsonEnum(fieldRename: FieldRename.snake)
enum PayoutStatus {
  held('Ditahan'),
  ready('Siap dicairkan'),
  paid('Dicairkan'),
  cancelled('Batal');

  const PayoutStatus(this.label);
  final String label;
}

@JsonEnum(fieldRename: FieldRename.snake)
enum RejectReason {
  full('Penuh'),
  closed('Tutup'),
  event('Ada acara');

  const RejectReason(this.label);
  final String label;
}

@JsonEnum(fieldRename: FieldRename.snake)
enum VerificationStatus { pending, verified, rejected }

@JsonEnum(fieldRename: FieldRename.snake)
enum RescheduleStatus { pending, approved, rejected, lapsed }

@JsonEnum(fieldRename: FieldRename.snake)
enum DisputeStatus { open, resolved }

@JsonEnum(fieldRename: FieldRename.snake)
enum DisputeOutcome {
  release('Cairkan ke mitra'),
  fullRefund('Refund penuh'),
  partialRefund('Refund sebagian'),
  noted('Dicatat'),
  warning('Peringatan'),
  damages('Ganti rugi');

  const DisputeOutcome(this.label);
  final String label;
}

@JsonEnum(fieldRename: FieldRename.snake)
enum PenaltyReason {
  partnerCancel('Mitra membatalkan booking yang sudah lunas'),
  disputeUpheld('Laporan penyewa dinyatakan benar admin');

  const PenaltyReason(this.label);
  final String label;
}

/// Alasan peringatan penyewa (`renter_warnings.reason`).
@JsonEnum(fieldRename: FieldRename.snake)
enum RenterWarningReason {
  reportWarning('Laporan mitra terbukti'),
  damagesOrdered('Diwajibkan ganti rugi'),
  damagesUnpaid('Ganti rugi tak dibayar');

  const RenterWarningReason(this.label);
  final String label;
}

@JsonEnum(fieldRename: FieldRename.snake)
enum NotificationType {
  bookingRequested,
  responseReminder,
  bookingAccepted,
  bookingRejected,
  bookingExpiredNoResponse,
  paymentReminder,
  paymentExpired,
  proofReceived,
  proofRejected,
  bookingPaid,
  rescheduleRequested,
  rescheduleApproved,
  rescheduleRejected,
  rescheduleLapsed,
  bookingCancelledByRenter,
  bookingCancelledByPartner,
  bookingCancelledForceMajeure,
  refundProcessing,
  refundDone,
  eventReminderRenter,
  eventReminderPartner,
  eventStarted,
  noShow,
  disputeOpened,
  disputeResolved,
  payoutReady,
  payoutPaid,
  venueApproved,
  venueRejected,
  partnerPenalty,
  ratingRequest,
  reviewReplied,
  paymentPartial,
  topupIssued,
  disputeResponded,
  disputeOverdue,
  renterWarning,
  damageClaim,
  refundAccountNeeded,
  recipientCorrected,
  qrisChanged,
}

@JsonEnum(fieldRename: FieldRename.snake)
enum Facility {
  privateRoom('Ruang privat'),
  projector('Proyektor'),
  powerOutlet('Colokan'),
  wifi('Wi-Fi'),
  whiteboard('Whiteboard'),
  airConditioner('AC');

  const Facility(this.label);
  final String label;
}
