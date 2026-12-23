// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'booking.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_Booking _$BookingFromJson(Map<String, dynamic> json) => _Booking(
  id: json['id'] as String,
  code: json['code'] as String,
  renterId: json['renter_id'] as String,
  organizationId: json['organization_id'] as String,
  roomId: json['room_id'] as String,
  venueId: json['venue_id'] as String,
  eventName: json['event_name'] as String,
  startsAt: DateTime.parse(json['starts_at'] as String),
  endsAt: DateTime.parse(json['ends_at'] as String),
  guestCount: (json['guest_count'] as num).toInt(),
  roomFee: (json['room_fee'] as num).toInt(),
  minOrderTotal: (json['min_order_total'] as num).toInt(),
  discount: (json['discount'] as num?)?.toInt() ?? 0,
  voucherId: json['voucher_id'] as String?,
  voucherDiscount: (json['voucher_discount'] as num?)?.toInt() ?? 0,
  serviceFee: (json['service_fee'] as num?)?.toInt() ?? 3000,
  uniqueCode: (json['unique_code'] as num?)?.toInt() ?? 0,
  totalAmount: (json['total_amount'] as num).toInt(),
  paidAmount: (json['paid_amount'] as num?)?.toInt() ?? 0,
  topupAmount: (json['topup_amount'] as num?)?.toInt(),
  createdAt: DateTime.parse(json['created_at'] as String),
  status:
      $enumDecodeNullable(_$BookingStatusEnumMap, json['status']) ??
      BookingStatus.pendingConfirmation,
  promoId: json['promo_id'] as String?,
  notes: json['notes'] as String?,
  rejectReason: $enumDecodeNullable(
    _$RejectReasonEnumMap,
    json['reject_reason'],
  ),
  acceptedAt: json['accepted_at'] == null
      ? null
      : DateTime.parse(json['accepted_at'] as String),
  responseDeadline: DateTime.parse(json['response_deadline'] as String),
  paymentDeadline: json['payment_deadline'] == null
      ? null
      : DateTime.parse(json['payment_deadline'] as String),
  paymentPausedRemainingSeconds:
      (json['payment_paused_remaining_seconds'] as num?)?.toInt(),
  reuploadDeadline: json['reupload_deadline'] == null
      ? null
      : DateTime.parse(json['reupload_deadline'] as String),
  reuploadCount: (json['reupload_count'] as num?)?.toInt() ?? 0,
  paidAt: json['paid_at'] == null
      ? null
      : DateTime.parse(json['paid_at'] as String),
  cancelDeadline: json['cancel_deadline'] == null
      ? null
      : DateTime.parse(json['cancel_deadline'] as String),
  checkedInAt: json['checked_in_at'] == null
      ? null
      : DateTime.parse(json['checked_in_at'] as String),
  completedAt: json['completed_at'] == null
      ? null
      : DateTime.parse(json['completed_at'] as String),
  rescheduleCount: (json['reschedule_count'] as num?)?.toInt() ?? 0,
  cancelledBy: $enumDecodeNullable(_$CancelledByEnumMap, json['cancelled_by']),
  cancelReason: json['cancel_reason'] as String?,
  cancelledAt: json['cancelled_at'] == null
      ? null
      : DateTime.parse(json['cancelled_at'] as String),
  qrisVersionId: json['qris_version_id'] as String?,
);

Map<String, dynamic> _$BookingToJson(_Booking instance) => <String, dynamic>{
  'id': instance.id,
  'code': instance.code,
  'renter_id': instance.renterId,
  'organization_id': instance.organizationId,
  'room_id': instance.roomId,
  'venue_id': instance.venueId,
  'event_name': instance.eventName,
  'starts_at': instance.startsAt.toIso8601String(),
  'ends_at': instance.endsAt.toIso8601String(),
  'guest_count': instance.guestCount,
  'room_fee': instance.roomFee,
  'min_order_total': instance.minOrderTotal,
  'discount': instance.discount,
  'voucher_id': ?instance.voucherId,
  'voucher_discount': instance.voucherDiscount,
  'service_fee': instance.serviceFee,
  'unique_code': instance.uniqueCode,
  'total_amount': instance.totalAmount,
  'paid_amount': instance.paidAmount,
  'topup_amount': ?instance.topupAmount,
  'created_at': instance.createdAt.toIso8601String(),
  'status': _$BookingStatusEnumMap[instance.status]!,
  'promo_id': ?instance.promoId,
  'notes': ?instance.notes,
  'reject_reason': ?_$RejectReasonEnumMap[instance.rejectReason],
  'accepted_at': ?instance.acceptedAt?.toIso8601String(),
  'response_deadline': instance.responseDeadline.toIso8601String(),
  'payment_deadline': ?instance.paymentDeadline?.toIso8601String(),
  'payment_paused_remaining_seconds': ?instance.paymentPausedRemainingSeconds,
  'reupload_deadline': ?instance.reuploadDeadline?.toIso8601String(),
  'reupload_count': instance.reuploadCount,
  'paid_at': ?instance.paidAt?.toIso8601String(),
  'cancel_deadline': ?instance.cancelDeadline?.toIso8601String(),
  'checked_in_at': ?instance.checkedInAt?.toIso8601String(),
  'completed_at': ?instance.completedAt?.toIso8601String(),
  'reschedule_count': instance.rescheduleCount,
  'cancelled_by': ?_$CancelledByEnumMap[instance.cancelledBy],
  'cancel_reason': ?instance.cancelReason,
  'cancelled_at': ?instance.cancelledAt?.toIso8601String(),
  'qris_version_id': ?instance.qrisVersionId,
};

const _$BookingStatusEnumMap = {
  BookingStatus.pendingConfirmation: 'pending_confirmation',
  BookingStatus.awaitingPayment: 'awaiting_payment',
  BookingStatus.awaitingVerification: 'awaiting_verification',
  BookingStatus.partiallyPaid: 'partially_paid',
  BookingStatus.paid: 'paid',
  BookingStatus.completed: 'completed',
  BookingStatus.rejected: 'rejected',
  BookingStatus.expired: 'expired',
  BookingStatus.cancelled: 'cancelled',
  BookingStatus.noShow: 'no_show',
};

const _$RejectReasonEnumMap = {
  RejectReason.full: 'full',
  RejectReason.closed: 'closed',
  RejectReason.event: 'event',
};

const _$CancelledByEnumMap = {
  CancelledBy.renter: 'renter',
  CancelledBy.partner: 'partner',
  CancelledBy.admin: 'admin',
};

_Payment _$PaymentFromJson(Map<String, dynamic> json) => _Payment(
  id: json['id'] as String,
  bookingId: json['booking_id'] as String,
  proofPath: json['proof_path'] as String,
  proofHash: json['proof_hash'] as String,
  confirmedAmount: (json['confirmed_amount'] as num?)?.toInt(),
  senderBank: json['sender_bank'] as String,
  senderAccountName: json['sender_account_name'] as String,
  status:
      $enumDecodeNullable(_$PaymentStatusEnumMap, json['status']) ??
      PaymentStatus.pending,
  rejectReason: json['reject_reason'] as String?,
  adminId: json['admin_id'] as String?,
  uploadedAt: DateTime.parse(json['uploaded_at'] as String),
  verifiedAt: json['verified_at'] == null
      ? null
      : DateTime.parse(json['verified_at'] as String),
  disputeId: json['dispute_id'] as String?,
  qrisVersionId: json['qris_version_id'] as String?,
);

Map<String, dynamic> _$PaymentToJson(_Payment instance) => <String, dynamic>{
  'id': instance.id,
  'booking_id': instance.bookingId,
  'proof_path': instance.proofPath,
  'proof_hash': instance.proofHash,
  'confirmed_amount': ?instance.confirmedAmount,
  'sender_bank': instance.senderBank,
  'sender_account_name': instance.senderAccountName,
  'status': _$PaymentStatusEnumMap[instance.status]!,
  'reject_reason': ?instance.rejectReason,
  'admin_id': ?instance.adminId,
  'uploaded_at': instance.uploadedAt.toIso8601String(),
  'verified_at': ?instance.verifiedAt?.toIso8601String(),
  'dispute_id': ?instance.disputeId,
  'qris_version_id': ?instance.qrisVersionId,
};

const _$PaymentStatusEnumMap = {
  PaymentStatus.pending: 'pending',
  PaymentStatus.valid: 'valid',
  PaymentStatus.rejected: 'rejected',
};

_Cancellation _$CancellationFromJson(Map<String, dynamic> json) =>
    _Cancellation(
      id: json['id'] as String,
      bookingId: json['booking_id'] as String,
      cancelledBy: $enumDecode(_$CancelledByEnumMap, json['cancelled_by']),
      refundAmount: (json['refund_amount'] as num).toInt(),
      requestedAt: DateTime.parse(json['requested_at'] as String),
      reason: json['reason'] as String?,
      status:
          $enumDecodeNullable(_$RefundStatusEnumMap, json['status']) ??
          RefundStatus.processing,
      refundBank: json['refund_bank'] as String?,
      refundAccountNumber: json['refund_account_number'] as String?,
      refundAccountName: json['refund_account_name'] as String?,
      sentFromBank: json['sent_from_bank'] as String?,
      sentFromAccountName: json['sent_from_account_name'] as String?,
      transferReference: json['transfer_reference'] as String?,
      proofPath: json['proof_path'] as String?,
      adminId: json['admin_id'] as String?,
      completedAt: json['completed_at'] == null
          ? null
          : DateTime.parse(json['completed_at'] as String),
      forceMajeure: json['force_majeure'] as bool? ?? false,
    );

Map<String, dynamic> _$CancellationToJson(_Cancellation instance) =>
    <String, dynamic>{
      'id': instance.id,
      'booking_id': instance.bookingId,
      'cancelled_by': _$CancelledByEnumMap[instance.cancelledBy]!,
      'refund_amount': instance.refundAmount,
      'requested_at': instance.requestedAt.toIso8601String(),
      'reason': ?instance.reason,
      'status': _$RefundStatusEnumMap[instance.status]!,
      'refund_bank': ?instance.refundBank,
      'refund_account_number': ?instance.refundAccountNumber,
      'refund_account_name': ?instance.refundAccountName,
      'sent_from_bank': ?instance.sentFromBank,
      'sent_from_account_name': ?instance.sentFromAccountName,
      'transfer_reference': ?instance.transferReference,
      'proof_path': ?instance.proofPath,
      'admin_id': ?instance.adminId,
      'completed_at': ?instance.completedAt?.toIso8601String(),
      'force_majeure': instance.forceMajeure,
    };

const _$RefundStatusEnumMap = {
  RefundStatus.processing: 'processing',
  RefundStatus.done: 'done',
};

_Payout _$PayoutFromJson(Map<String, dynamic> json) => _Payout(
  id: json['id'] as String,
  bookingId: json['booking_id'] as String,
  partnerId: json['partner_id'] as String,
  gross: (json['gross'] as num).toInt(),
  partnerFee: (json['partner_fee'] as num).toInt(),
  net: (json['net'] as num).toInt(),
  readyAt: DateTime.parse(json['ready_at'] as String),
  recipientBank: json['recipient_bank'] as String,
  recipientAccountNumber: json['recipient_account_number'] as String,
  recipientAccountName: json['recipient_account_name'] as String,
  status:
      $enumDecodeNullable(_$PayoutStatusEnumMap, json['status']) ??
      PayoutStatus.held,
  sentFromBank: json['sent_from_bank'] as String?,
  sentFromAccountName: json['sent_from_account_name'] as String?,
  transferReference: json['transfer_reference'] as String?,
  proofPath: json['proof_path'] as String?,
  adminId: json['admin_id'] as String?,
  paidAt: json['paid_at'] == null
      ? null
      : DateTime.parse(json['paid_at'] as String),
  heldByDispute: json['held_by_dispute'] as bool? ?? false,
);

Map<String, dynamic> _$PayoutToJson(_Payout instance) => <String, dynamic>{
  'id': instance.id,
  'booking_id': instance.bookingId,
  'partner_id': instance.partnerId,
  'gross': instance.gross,
  'partner_fee': instance.partnerFee,
  'net': instance.net,
  'ready_at': instance.readyAt.toIso8601String(),
  'recipient_bank': instance.recipientBank,
  'recipient_account_number': instance.recipientAccountNumber,
  'recipient_account_name': instance.recipientAccountName,
  'status': _$PayoutStatusEnumMap[instance.status]!,
  'sent_from_bank': ?instance.sentFromBank,
  'sent_from_account_name': ?instance.sentFromAccountName,
  'transfer_reference': ?instance.transferReference,
  'proof_path': ?instance.proofPath,
  'admin_id': ?instance.adminId,
  'paid_at': ?instance.paidAt?.toIso8601String(),
  'held_by_dispute': instance.heldByDispute,
};

const _$PayoutStatusEnumMap = {
  PayoutStatus.held: 'held',
  PayoutStatus.ready: 'ready',
  PayoutStatus.paid: 'paid',
  PayoutStatus.cancelled: 'cancelled',
};

_Rating _$RatingFromJson(Map<String, dynamic> json) => _Rating(
  id: json['id'] as String,
  bookingId: json['booking_id'] as String,
  value: (json['value'] as num).toInt(),
  labels:
      (json['labels'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      const [],
  comment: json['comment'] as String?,
  anonymous: json['anonymous'] as bool? ?? false,
  reply: json['reply'] as String?,
  repliedAt: json['replied_at'] == null
      ? null
      : DateTime.parse(json['replied_at'] as String),
  hiddenAt: json['hidden_at'] == null
      ? null
      : DateTime.parse(json['hidden_at'] as String),
  hiddenReason: json['hidden_reason'] as String?,
  createdAt: DateTime.parse(json['created_at'] as String),
);

Map<String, dynamic> _$RatingToJson(_Rating instance) => <String, dynamic>{
  'id': instance.id,
  'booking_id': instance.bookingId,
  'value': instance.value,
  'labels': instance.labels,
  'comment': ?instance.comment,
  'anonymous': instance.anonymous,
  'reply': ?instance.reply,
  'replied_at': ?instance.repliedAt?.toIso8601String(),
  'hidden_at': ?instance.hiddenAt?.toIso8601String(),
  'hidden_reason': ?instance.hiddenReason,
  'created_at': instance.createdAt.toIso8601String(),
};

_Dispute _$DisputeFromJson(Map<String, dynamic> json) => _Dispute(
  id: json['id'] as String,
  bookingId: json['booking_id'] as String,
  reporterId: json['reporter_id'] as String,
  reporterRole: $enumDecode(_$UserRoleEnumMap, json['reporter_role']),
  description: json['description'] as String,
  evidencePaths:
      (json['evidence_paths'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList() ??
      const [],
  status:
      $enumDecodeNullable(_$DisputeStatusEnumMap, json['status']) ??
      DisputeStatus.open,
  partnerResponse: json['partner_response'] as String?,
  partnerEvidencePaths:
      (json['partner_evidence_paths'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList() ??
      const [],
  partnerRespondedAt: json['partner_responded_at'] == null
      ? null
      : DateTime.parse(json['partner_responded_at'] as String),
  respondOverdue: json['respond_overdue'] as bool? ?? false,
  renterResponse: json['renter_response'] as String?,
  renterEvidencePaths:
      (json['renter_evidence_paths'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList() ??
      const [],
  renterRespondedAt: json['renter_responded_at'] == null
      ? null
      : DateTime.parse(json['renter_responded_at'] as String),
  damagesRequested: (json['damages_requested'] as num?)?.toInt(),
  damagesAmount: (json['damages_amount'] as num?)?.toInt(),
  damagesPaid: (json['damages_paid'] as num?)?.toInt() ?? 0,
  damagesDueAt: json['damages_due_at'] == null
      ? null
      : DateTime.parse(json['damages_due_at'] as String),
  damagesOverdueAt: json['damages_overdue_at'] == null
      ? null
      : DateTime.parse(json['damages_overdue_at'] as String),
  damagesWaivedAt: json['damages_waived_at'] == null
      ? null
      : DateTime.parse(json['damages_waived_at'] as String),
  damagesWaiveReason: json['damages_waive_reason'] as String?,
  damagesForwardedAt: json['damages_forwarded_at'] == null
      ? null
      : DateTime.parse(json['damages_forwarded_at'] as String),
  damagesForwardReference: json['damages_forward_reference'] as String?,
  damagesRecipientBank: json['damages_recipient_bank'] as String?,
  damagesRecipientAccountNumber:
      json['damages_recipient_account_number'] as String?,
  damagesRecipientAccountName:
      json['damages_recipient_account_name'] as String?,
  damagesQrisVersionId: json['damages_qris_version_id'] as String?,
  outcome: $enumDecodeNullable(_$DisputeOutcomeEnumMap, json['outcome']),
  partialRefundAmount: (json['partial_refund_amount'] as num?)?.toInt(),
  adminNote: json['admin_note'] as String?,
  adminId: json['admin_id'] as String?,
  openedAt: DateTime.parse(json['opened_at'] as String),
  resolvedAt: json['resolved_at'] == null
      ? null
      : DateTime.parse(json['resolved_at'] as String),
);

Map<String, dynamic> _$DisputeToJson(_Dispute instance) => <String, dynamic>{
  'id': instance.id,
  'booking_id': instance.bookingId,
  'reporter_id': instance.reporterId,
  'reporter_role': _$UserRoleEnumMap[instance.reporterRole]!,
  'description': instance.description,
  'evidence_paths': instance.evidencePaths,
  'status': _$DisputeStatusEnumMap[instance.status]!,
  'partner_response': ?instance.partnerResponse,
  'partner_evidence_paths': instance.partnerEvidencePaths,
  'partner_responded_at': ?instance.partnerRespondedAt?.toIso8601String(),
  'respond_overdue': instance.respondOverdue,
  'renter_response': ?instance.renterResponse,
  'renter_evidence_paths': instance.renterEvidencePaths,
  'renter_responded_at': ?instance.renterRespondedAt?.toIso8601String(),
  'damages_requested': ?instance.damagesRequested,
  'damages_amount': ?instance.damagesAmount,
  'damages_paid': instance.damagesPaid,
  'damages_due_at': ?instance.damagesDueAt?.toIso8601String(),
  'damages_overdue_at': ?instance.damagesOverdueAt?.toIso8601String(),
  'damages_waived_at': ?instance.damagesWaivedAt?.toIso8601String(),
  'damages_waive_reason': ?instance.damagesWaiveReason,
  'damages_forwarded_at': ?instance.damagesForwardedAt?.toIso8601String(),
  'damages_forward_reference': ?instance.damagesForwardReference,
  'damages_recipient_bank': ?instance.damagesRecipientBank,
  'damages_recipient_account_number': ?instance.damagesRecipientAccountNumber,
  'damages_recipient_account_name': ?instance.damagesRecipientAccountName,
  'damages_qris_version_id': ?instance.damagesQrisVersionId,
  'outcome': ?_$DisputeOutcomeEnumMap[instance.outcome],
  'partial_refund_amount': ?instance.partialRefundAmount,
  'admin_note': ?instance.adminNote,
  'admin_id': ?instance.adminId,
  'opened_at': instance.openedAt.toIso8601String(),
  'resolved_at': ?instance.resolvedAt?.toIso8601String(),
};

const _$UserRoleEnumMap = {
  UserRole.renter: 'renter',
  UserRole.partner: 'partner',
  UserRole.admin: 'admin',
};

const _$DisputeStatusEnumMap = {
  DisputeStatus.open: 'open',
  DisputeStatus.resolved: 'resolved',
};

const _$DisputeOutcomeEnumMap = {
  DisputeOutcome.release: 'release',
  DisputeOutcome.fullRefund: 'full_refund',
  DisputeOutcome.partialRefund: 'partial_refund',
  DisputeOutcome.noted: 'noted',
  DisputeOutcome.warning: 'warning',
  DisputeOutcome.damages: 'damages',
};

_RescheduleRequest _$RescheduleRequestFromJson(Map<String, dynamic> json) =>
    _RescheduleRequest(
      id: json['id'] as String,
      bookingId: json['booking_id'] as String,
      oldStartsAt: DateTime.parse(json['old_starts_at'] as String),
      oldEndsAt: DateTime.parse(json['old_ends_at'] as String),
      newStartsAt: DateTime.parse(json['new_starts_at'] as String),
      newEndsAt: DateTime.parse(json['new_ends_at'] as String),
      requestedAt: DateTime.parse(json['requested_at'] as String),
      responseDeadline: DateTime.parse(json['response_deadline'] as String),
      status:
          $enumDecodeNullable(_$RescheduleStatusEnumMap, json['status']) ??
          RescheduleStatus.pending,
      respondedAt: json['responded_at'] == null
          ? null
          : DateTime.parse(json['responded_at'] as String),
    );

Map<String, dynamic> _$RescheduleRequestToJson(_RescheduleRequest instance) =>
    <String, dynamic>{
      'id': instance.id,
      'booking_id': instance.bookingId,
      'old_starts_at': instance.oldStartsAt.toIso8601String(),
      'old_ends_at': instance.oldEndsAt.toIso8601String(),
      'new_starts_at': instance.newStartsAt.toIso8601String(),
      'new_ends_at': instance.newEndsAt.toIso8601String(),
      'requested_at': instance.requestedAt.toIso8601String(),
      'response_deadline': instance.responseDeadline.toIso8601String(),
      'status': _$RescheduleStatusEnumMap[instance.status]!,
      'responded_at': ?instance.respondedAt?.toIso8601String(),
    };

const _$RescheduleStatusEnumMap = {
  RescheduleStatus.pending: 'pending',
  RescheduleStatus.approved: 'approved',
  RescheduleStatus.rejected: 'rejected',
  RescheduleStatus.lapsed: 'lapsed',
};

_RenterWarning _$RenterWarningFromJson(Map<String, dynamic> json) =>
    _RenterWarning(
      id: json['id'] as String,
      renterId: json['renter_id'] as String,
      bookingId: json['booking_id'] as String,
      disputeId: json['dispute_id'] as String?,
      reason: $enumDecode(_$RenterWarningReasonEnumMap, json['reason']),
      createdAt: DateTime.parse(json['created_at'] as String),
    );

Map<String, dynamic> _$RenterWarningToJson(_RenterWarning instance) =>
    <String, dynamic>{
      'id': instance.id,
      'renter_id': instance.renterId,
      'booking_id': instance.bookingId,
      'dispute_id': ?instance.disputeId,
      'reason': _$RenterWarningReasonEnumMap[instance.reason]!,
      'created_at': instance.createdAt.toIso8601String(),
    };

const _$RenterWarningReasonEnumMap = {
  RenterWarningReason.reportWarning: 'report_warning',
  RenterWarningReason.damagesOrdered: 'damages_ordered',
  RenterWarningReason.damagesUnpaid: 'damages_unpaid',
};

_PartnerPenalty _$PartnerPenaltyFromJson(Map<String, dynamic> json) =>
    _PartnerPenalty(
      id: json['id'] as String,
      partnerId: json['partner_id'] as String,
      bookingId: json['booking_id'] as String,
      reason: $enumDecode(_$PenaltyReasonEnumMap, json['reason']),
      createdAt: DateTime.parse(json['created_at'] as String),
    );

Map<String, dynamic> _$PartnerPenaltyToJson(_PartnerPenalty instance) =>
    <String, dynamic>{
      'id': instance.id,
      'partner_id': instance.partnerId,
      'booking_id': instance.bookingId,
      'reason': _$PenaltyReasonEnumMap[instance.reason]!,
      'created_at': instance.createdAt.toIso8601String(),
    };

const _$PenaltyReasonEnumMap = {
  PenaltyReason.partnerCancel: 'partner_cancel',
  PenaltyReason.disputeUpheld: 'dispute_upheld',
};
