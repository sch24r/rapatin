import 'package:freezed_annotation/freezed_annotation.dart';

import '../core/policy/booking_rules.dart';
import 'bank_account.dart';
import 'enums.dart';
import 'venue.dart';

part 'booking.freezed.dart';
part 'booking.g.dart';

@freezed
abstract class Booking with _$Booking {
  const Booking._();
  const factory Booking({
    required String id,
    required String code,
    required String renterId,
    required String organizationId,
    required String roomId,
    required String venueId,
    required String eventName,
    required DateTime startsAt,
    required DateTime endsAt,
    required int guestCount,
    required int roomFee,
    required int minOrderTotal,
    @Default(0) int discount,
    String? voucherId,

    /// Potongan voucher (ditanggung Rapatin, payout mitra tak berubah).
    @Default(0) int voucherDiscount,
    @Default(3000) int serviceFee,
    @Default(0) int uniqueCode,
    required int totalAmount,

    /// Total nominal valid yang sudah masuk (ditetapkan admin per bukti).
    @Default(0) int paidAmount,

    /// Nominal QRIS sisa yang diterbitkan admin; null = belum diterbitkan.
    int? topupAmount,
    required DateTime createdAt,
    @Default(BookingStatus.pendingConfirmation) BookingStatus status,
    String? promoId,
    String? notes,
    RejectReason? rejectReason,
    DateTime? acceptedAt,
    required DateTime responseDeadline,
    DateTime? paymentDeadline,

    /// Sisa waktu bayar (detik) yang dibekukan saat bukti menunggu verifikasi.
    int? paymentPausedRemainingSeconds,
    DateTime? reuploadDeadline,
    @Default(0) int reuploadCount,
    DateTime? paidAt,
    DateTime? cancelDeadline,
    DateTime? checkedInAt,
    DateTime? completedAt,
    @Default(0) int rescheduleCount,
    CancelledBy? cancelledBy,
    String? cancelReason,
    DateTime? cancelledAt,

    /// Versi QRIS yang dikunci saat booking dibuat. `null` = data lama (QRIS aktif).
    String? qrisVersionId,
  }) = _Booking;

  factory Booking.fromJson(Map<String, dynamic> json) =>
      _$BookingFromJson(json);

  int get durationMinutes => endsAt.difference(startsAt).inMinutes;
  double get durationHours => durationMinutes / 60;

  /// Sisa tagihan yang belum dibayar.
  int get remainingAmount => (totalAmount - paidAmount).clamp(0, totalAmount);

  /// Gagal sebelum lunas (ditolak/kedaluwarsa/batal) melepas voucher.
  bool get holdsVoucher =>
      voucherId != null &&
      status != BookingStatus.rejected &&
      status != BookingStatus.expired &&
      !(status == BookingStatus.cancelled && paidAt == null);

  PriceBreakdown get price => PriceBreakdown(
    roomFee: roomFee,
    minOrderTotal: minOrderTotal,
    discount: discount,
    voucherDiscount: voucherDiscount,
    uniqueCode: uniqueCode,
  );
}

@freezed
abstract class Payment with _$Payment {
  const factory Payment({
    required String id,
    required String bookingId,
    required String proofPath,
    required String proofHash,

    /// Nominal yang ditetapkan admin saat verifikasi (null sampai diverifikasi).
    int? confirmedAmount,
    required String senderBank,
    required String senderAccountName,
    @Default(PaymentStatus.pending) PaymentStatus status,
    String? rejectReason,
    String? adminId,
    required DateTime uploadedAt,
    DateTime? verifiedAt,

    /// Terisi bila pembayaran ini untuk ganti rugi sengketa (bukan booking).
    String? disputeId,

    /// Versi QRIS yang dipakai transaksi ini saat bukti diunggah.
    String? qrisVersionId,
  }) = _Payment;

  factory Payment.fromJson(Map<String, dynamic> json) =>
      _$PaymentFromJson(json);
}

@freezed
abstract class Cancellation with _$Cancellation {
  const Cancellation._();
  const factory Cancellation({
    required String id,
    required String bookingId,
    required CancelledBy cancelledBy,
    required int refundAmount,
    required DateTime requestedAt,
    String? reason,
    @Default(RefundStatus.processing) RefundStatus status,
    String? refundBank,
    String? refundAccountNumber,
    String? refundAccountName,
    String? sentFromBank,
    String? sentFromAccountName,
    String? transferReference,
    String? proofPath,
    String? adminId,
    DateTime? completedAt,
    @Default(false) bool forceMajeure,
  }) = _Cancellation;

  factory Cancellation.fromJson(Map<String, dynamic> json) =>
      _$CancellationFromJson(json);

  bool get hasRefund => refundAmount > 0;
  DateTime get refundDeadline => BookingRules.refundDeadline(requestedAt);
}

@freezed
abstract class Payout with _$Payout {
  const Payout._();
  const factory Payout({
    required String id,
    required String bookingId,
    required String partnerId,
    required int gross,
    required int partnerFee,
    required int net,
    required DateTime readyAt,
    required String recipientBank,
    required String recipientAccountNumber,
    required String recipientAccountName,
    @Default(PayoutStatus.held) PayoutStatus status,
    String? sentFromBank,
    String? sentFromAccountName,
    String? transferReference,
    String? proofPath,
    String? adminId,
    DateTime? paidAt,
    @Default(false) bool heldByDispute,
  }) = _Payout;

  factory Payout.fromJson(Map<String, dynamic> json) => _$PayoutFromJson(json);

  DateTime get adminDeadline => BookingRules.payoutAdminDeadline(readyAt);
}

/// Ulasan penyewa untuk booking yang selesai (satu per booking).
@freezed
abstract class Rating with _$Rating {
  const factory Rating({
    required String id,
    required String bookingId,
    required int value,
    @Default([]) List<String> labels,
    String? comment,

    /// Nama penyewa disamarkan di daftar ulasan publik.
    @Default(false) bool anonymous,

    /// Balasan mitra (satu per ulasan, boleh diubah/dikosongkan).
    String? reply,
    DateTime? repliedAt,

    /// Moderasi admin: disembunyikan dari daftar publik (tetap tersimpan).
    DateTime? hiddenAt,
    String? hiddenReason,
    required DateTime createdAt,
  }) = _Rating;

  factory Rating.fromJson(Map<String, dynamic> json) => _$RatingFromJson(json);
}

@freezed
abstract class Dispute with _$Dispute {
  const Dispute._();
  const factory Dispute({
    required String id,
    required String bookingId,
    required String reporterId,
    required UserRole reporterRole,
    required String description,
    @Default([]) List<String> evidencePaths,
    @Default(DisputeStatus.open) DisputeStatus status,
    String? partnerResponse,
    @Default([]) List<String> partnerEvidencePaths,
    DateTime? partnerRespondedAt,
    @Default(false) bool respondOverdue,
    String? renterResponse,
    @Default([]) List<String> renterEvidencePaths,
    DateTime? renterRespondedAt,
    int? damagesRequested,
    int? damagesAmount,
    @Default(0) int damagesPaid,
    DateTime? damagesDueAt,
    DateTime? damagesOverdueAt,
    DateTime? damagesWaivedAt,
    String? damagesWaiveReason,
    DateTime? damagesForwardedAt,
    String? damagesForwardReference,

    /// Rekening mitra penerima ganti rugi, dikunci saat keputusan `damages`.
    String? damagesRecipientBank,
    String? damagesRecipientAccountNumber,
    String? damagesRecipientAccountName,

    /// Versi QRIS yang dikunci saat keputusan `damages`.
    String? damagesQrisVersionId,
    DisputeOutcome? outcome,
    int? partialRefundAmount,
    String? adminNote,
    String? adminId,
    required DateTime openedAt,
    DateTime? resolvedAt,
  }) = _Dispute;

  factory Dispute.fromJson(Map<String, dynamic> json) =>
      _$DisputeFromJson(json);

  bool get isPartnerReport => reporterRole == UserRole.partner;

  /// Ganti rugi diputuskan admin.
  bool get hasDamages => damagesAmount != null;
  int get damagesRemaining => (damagesAmount ?? 0) - damagesPaid;
  bool get damagesSettled =>
      hasDamages && (damagesRemaining <= 0 || damagesWaivedAt != null);

  /// Penyewa diblokir booking baru: tenggakan lewat tenggat dan belum lunas/dibebaskan.
  bool get blocksRenter =>
      hasDamages && damagesOverdueAt != null && !damagesSettled;

  /// Rekening mitra untuk meneruskan ganti rugi (snapshot saat keputusan).
  BankAccount? get damagesRecipient => damagesRecipientAccountNumber == null
      ? null
      : BankAccount(
          bank: damagesRecipientBank ?? '',
          accountNumber: damagesRecipientAccountNumber,
          accountName: damagesRecipientAccountName ?? '',
        );

  DateTime get partnerDeadline => BookingRules.disputePartnerDeadline(openedAt);
  DateTime get adminDeadline => BookingRules.disputeAdminDeadline(openedAt);
}

@freezed
abstract class RescheduleRequest with _$RescheduleRequest {
  const factory RescheduleRequest({
    required String id,
    required String bookingId,
    required DateTime oldStartsAt,
    required DateTime oldEndsAt,
    required DateTime newStartsAt,
    required DateTime newEndsAt,
    required DateTime requestedAt,
    required DateTime responseDeadline,
    @Default(RescheduleStatus.pending) RescheduleStatus status,
    DateTime? respondedAt,
  }) = _RescheduleRequest;

  factory RescheduleRequest.fromJson(Map<String, dynamic> json) =>
      _$RescheduleRequestFromJson(json);
}

@freezed
abstract class RenterWarning with _$RenterWarning {
  const factory RenterWarning({
    required String id,
    required String renterId,
    required String bookingId,
    String? disputeId,
    required RenterWarningReason reason,
    required DateTime createdAt,
  }) = _RenterWarning;

  factory RenterWarning.fromJson(Map<String, dynamic> json) =>
      _$RenterWarningFromJson(json);
}

/// Peringatan dihitung per kasus: dua catatan dari satu sengketa (ganti rugi
/// diputuskan, lalu tak dibayar) hanya menyumbang satu ke ambang "bermasalah".
extension RenterWarningKasus on Iterable<RenterWarning> {
  int get kasus => {for (final w in this) w.disputeId ?? w.id}.length;
}

@freezed
abstract class PartnerPenalty with _$PartnerPenalty {
  const factory PartnerPenalty({
    required String id,
    required String partnerId,
    required String bookingId,
    required PenaltyReason reason,
    required DateTime createdAt,
  }) = _PartnerPenalty;

  factory PartnerPenalty.fromJson(Map<String, dynamic> json) =>
      _$PartnerPenaltyFromJson(json);
}

/// Booking + data gabungan untuk layar (setara `select=*,rooms(*),venues(*)`
/// di PostgREST).
@freezed
abstract class BookingView with _$BookingView {
  const BookingView._();
  const factory BookingView({
    required Booking booking,
    required Venue venue,
    required Room room,
    required String renterName,
    required String organizationName,
    @Default([]) List<Payment> payments,

    /// Pembayaran ganti rugi sengketa (terpisah dari pembayaran booking).
    @Default([]) List<Payment> damagesPayments,
    Cancellation? cancellation,
    Payout? payout,
    @Default([]) List<Dispute> disputes,
    RescheduleRequest? reschedule,

    /// Ulasan penyewa; null bila belum dinilai.
    Rating? rating,

    /// Hanya terisi bila booking sudah lunas (kontak disembunyikan sebelumnya).
    VenueContact? contact,
  }) = _BookingView;

  Payment? get latestPayment => payments.isEmpty ? null : payments.last;
  String get code => booking.code;
  BookingStatus get status => booking.status;
}
