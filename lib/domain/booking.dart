import 'package:freezed_annotation/freezed_annotation.dart';

import '../core/policy/booking_rules.dart';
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
    @Default(3000) int serviceFee,
    @Default(0) int uniqueCode,
    required int totalAmount,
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
  }) = _Booking;

  factory Booking.fromJson(Map<String, dynamic> json) =>
      _$BookingFromJson(json);

  int get durationMinutes => endsAt.difference(startsAt).inMinutes;
  double get durationHours => durationMinutes / 60;

  PriceBreakdown get price => PriceBreakdown(
    roomFee: roomFee,
    minOrderTotal: minOrderTotal,
    discount: discount,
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
    required int transferredAmount,
    required String senderBank,
    required String senderAccountName,
    @Default(PaymentStatus.pending) PaymentStatus status,
    String? rejectReason,
    String? adminId,
    required DateTime uploadedAt,
    DateTime? verifiedAt,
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
    DisputeOutcome? outcome,
    int? partialRefundAmount,
    String? adminNote,
    String? adminId,
    required DateTime openedAt,
    DateTime? resolvedAt,
  }) = _Dispute;

  factory Dispute.fromJson(Map<String, dynamic> json) =>
      _$DisputeFromJson(json);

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
