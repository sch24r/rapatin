// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'account.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_Profile _$ProfileFromJson(Map<String, dynamic> json) => _Profile(
  id: json['id'] as String,
  role: $enumDecode(_$UserRoleEnumMap, json['role']),
  name: json['name'] as String,
  email: json['email'] as String,
  phone: json['phone'] as String?,
  campus: json['campus'] as String?,
  partnerPosition: json['partner_position'] as String?,
  avatarPath: json['avatar_path'] as String?,
  payoutAccount: json['payout_account'] == null
      ? null
      : BankAccount.fromJson(json['payout_account'] as Map<String, dynamic>),
  createdAt: json['created_at'] == null
      ? null
      : DateTime.parse(json['created_at'] as String),
  suspendedAt: json['suspended_at'] == null
      ? null
      : DateTime.parse(json['suspended_at'] as String),
  suspendReason: json['suspend_reason'] as String?,
  deletedAt: json['deleted_at'] == null
      ? null
      : DateTime.parse(json['deleted_at'] as String),
);

Map<String, dynamic> _$ProfileToJson(_Profile instance) => <String, dynamic>{
  'id': instance.id,
  'role': _$UserRoleEnumMap[instance.role]!,
  'name': instance.name,
  'email': instance.email,
  'phone': ?instance.phone,
  'campus': ?instance.campus,
  'partner_position': ?instance.partnerPosition,
  'avatar_path': ?instance.avatarPath,
  'payout_account': ?instance.payoutAccount?.toJson(),
  'created_at': ?instance.createdAt?.toIso8601String(),
  'suspended_at': ?instance.suspendedAt?.toIso8601String(),
  'suspend_reason': ?instance.suspendReason,
  'deleted_at': ?instance.deletedAt?.toIso8601String(),
};

const _$UserRoleEnumMap = {
  UserRole.renter: 'renter',
  UserRole.partner: 'partner',
  UserRole.admin: 'admin',
};

_Organization _$OrganizationFromJson(Map<String, dynamic> json) =>
    _Organization(
      id: json['id'] as String,
      ownerId: json['owner_id'] as String,
      name: json['name'] as String,
      type: json['type'] as String? ?? 'Organisasi',
      position: json['position'] as String? ?? 'Ketua',
      campus: json['campus'] as String?,
      groupSize: (json['group_size'] as num?)?.toInt(),
      budgetPerPerson: (json['budget_per_person'] as num?)?.toInt(),
      archivedAt: json['archived_at'] == null
          ? null
          : DateTime.parse(json['archived_at'] as String),
    );

Map<String, dynamic> _$OrganizationToJson(_Organization instance) =>
    <String, dynamic>{
      'id': instance.id,
      'owner_id': instance.ownerId,
      'name': instance.name,
      'type': instance.type,
      'position': instance.position,
      'campus': ?instance.campus,
      'group_size': ?instance.groupSize,
      'budget_per_person': ?instance.budgetPerPerson,
      'archived_at': ?instance.archivedAt?.toIso8601String(),
    };

_PaymentSettings _$PaymentSettingsFromJson(Map<String, dynamic> json) =>
    _PaymentSettings(
      qrisEmv: json['qris_emv'] as String?,
      merchantName: json['merchant_name'] as String?,
      nmid: json['nmid'] as String?,
      qrisVersionId: json['qris_version_id'] as String?,
      updatedBy: json['updated_by'] as String?,
      updatedAt: json['updated_at'] == null
          ? null
          : DateTime.parse(json['updated_at'] as String),
      disbursementAccount: json['disbursement_account'] == null
          ? null
          : BankAccount.fromJson(
              json['disbursement_account'] as Map<String, dynamic>,
            ),
    );

Map<String, dynamic> _$PaymentSettingsToJson(_PaymentSettings instance) =>
    <String, dynamic>{
      'qris_emv': ?instance.qrisEmv,
      'merchant_name': ?instance.merchantName,
      'nmid': ?instance.nmid,
      'qris_version_id': ?instance.qrisVersionId,
      'updated_by': ?instance.updatedBy,
      'updated_at': ?instance.updatedAt?.toIso8601String(),
      'disbursement_account': ?instance.disbursementAccount?.toJson(),
    };

_AppNotification _$AppNotificationFromJson(Map<String, dynamic> json) =>
    _AppNotification(
      id: json['id'] as String,
      recipientId: json['recipient_id'] as String,
      type: $enumDecode(_$NotificationTypeEnumMap, json['type']),
      title: json['title'] as String,
      body: json['body'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
      bookingId: json['booking_id'] as String?,
      data: json['data'] as Map<String, dynamic>? ?? const {},
      readAt: json['read_at'] == null
          ? null
          : DateTime.parse(json['read_at'] as String),
      dismissedAt: json['dismissed_at'] == null
          ? null
          : DateTime.parse(json['dismissed_at'] as String),
    );

Map<String, dynamic> _$AppNotificationToJson(_AppNotification instance) =>
    <String, dynamic>{
      'id': instance.id,
      'recipient_id': instance.recipientId,
      'type': _$NotificationTypeEnumMap[instance.type]!,
      'title': instance.title,
      'body': instance.body,
      'created_at': instance.createdAt.toIso8601String(),
      'booking_id': ?instance.bookingId,
      'data': instance.data,
      'read_at': ?instance.readAt?.toIso8601String(),
      'dismissed_at': ?instance.dismissedAt?.toIso8601String(),
    };

const _$NotificationTypeEnumMap = {
  NotificationType.bookingRequested: 'booking_requested',
  NotificationType.responseReminder: 'response_reminder',
  NotificationType.bookingAccepted: 'booking_accepted',
  NotificationType.bookingRejected: 'booking_rejected',
  NotificationType.bookingExpiredNoResponse: 'booking_expired_no_response',
  NotificationType.paymentReminder: 'payment_reminder',
  NotificationType.paymentExpired: 'payment_expired',
  NotificationType.proofReceived: 'proof_received',
  NotificationType.proofRejected: 'proof_rejected',
  NotificationType.bookingPaid: 'booking_paid',
  NotificationType.rescheduleRequested: 'reschedule_requested',
  NotificationType.rescheduleApproved: 'reschedule_approved',
  NotificationType.rescheduleRejected: 'reschedule_rejected',
  NotificationType.rescheduleLapsed: 'reschedule_lapsed',
  NotificationType.bookingCancelledByRenter: 'booking_cancelled_by_renter',
  NotificationType.bookingCancelledByPartner: 'booking_cancelled_by_partner',
  NotificationType.bookingCancelledForceMajeure:
      'booking_cancelled_force_majeure',
  NotificationType.refundProcessing: 'refund_processing',
  NotificationType.refundDone: 'refund_done',
  NotificationType.eventReminderRenter: 'event_reminder_renter',
  NotificationType.eventReminderPartner: 'event_reminder_partner',
  NotificationType.eventStarted: 'event_started',
  NotificationType.noShow: 'no_show',
  NotificationType.disputeOpened: 'dispute_opened',
  NotificationType.disputeResolved: 'dispute_resolved',
  NotificationType.payoutReady: 'payout_ready',
  NotificationType.payoutPaid: 'payout_paid',
  NotificationType.venueApproved: 'venue_approved',
  NotificationType.venueRejected: 'venue_rejected',
  NotificationType.partnerPenalty: 'partner_penalty',
  NotificationType.ratingRequest: 'rating_request',
  NotificationType.reviewReplied: 'review_replied',
  NotificationType.paymentPartial: 'payment_partial',
  NotificationType.topupIssued: 'topup_issued',
  NotificationType.disputeResponded: 'dispute_responded',
  NotificationType.disputeOverdue: 'dispute_overdue',
  NotificationType.renterWarning: 'renter_warning',
  NotificationType.damageClaim: 'damage_claim',
  NotificationType.refundAccountNeeded: 'refund_account_needed',
  NotificationType.recipientCorrected: 'recipient_corrected',
  NotificationType.qrisChanged: 'qris_changed',
};

_AdminLog _$AdminLogFromJson(Map<String, dynamic> json) => _AdminLog(
  id: json['id'] as String,
  adminId: json['admin_id'] as String,
  action: json['action'] as String,
  tableName: json['table_name'] as String,
  rowId: json['row_id'] as String,
  createdAt: DateTime.parse(json['created_at'] as String),
  note: json['note'] as String?,
);

Map<String, dynamic> _$AdminLogToJson(_AdminLog instance) => <String, dynamic>{
  'id': instance.id,
  'admin_id': instance.adminId,
  'action': instance.action,
  'table_name': instance.tableName,
  'row_id': instance.rowId,
  'created_at': instance.createdAt.toIso8601String(),
  'note': ?instance.note,
};

_QrisVersion _$QrisVersionFromJson(Map<String, dynamic> json) => _QrisVersion(
  id: json['id'] as String,
  qrisEmv: json['qris_emv'] as String,
  merchantName: json['merchant_name'] as String?,
  nmid: json['nmid'] as String?,
  createdAt: DateTime.parse(json['created_at'] as String),
);

Map<String, dynamic> _$QrisVersionToJson(_QrisVersion instance) =>
    <String, dynamic>{
      'id': instance.id,
      'qris_emv': instance.qrisEmv,
      'merchant_name': ?instance.merchantName,
      'nmid': ?instance.nmid,
      'created_at': instance.createdAt.toIso8601String(),
    };

_RecipientCorrection _$RecipientCorrectionFromJson(Map<String, dynamic> json) =>
    _RecipientCorrection(
      id: json['id'] as String,
      kind: $enumDecode(_$RecipientKindEnumMap, json['kind']),
      itemId: json['item_id'] as String,
      bookingId: json['booking_id'] as String,
      ownerId: json['owner_id'] as String,
      threadId: json['thread_id'] as String,
      lastMessageId: json['last_message_id'] as String,
      oldBank: json['old_bank'] as String?,
      oldAccountNumber: json['old_account_number'] as String?,
      oldAccountName: json['old_account_name'] as String?,
      newBank: json['new_bank'] as String,
      newAccountNumber: json['new_account_number'] as String,
      newAccountName: json['new_account_name'] as String,
      reason: json['reason'] as String,
      adminId: json['admin_id'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
    );

Map<String, dynamic> _$RecipientCorrectionToJson(
  _RecipientCorrection instance,
) => <String, dynamic>{
  'id': instance.id,
  'kind': _$RecipientKindEnumMap[instance.kind]!,
  'item_id': instance.itemId,
  'booking_id': instance.bookingId,
  'owner_id': instance.ownerId,
  'thread_id': instance.threadId,
  'last_message_id': instance.lastMessageId,
  'old_bank': ?instance.oldBank,
  'old_account_number': ?instance.oldAccountNumber,
  'old_account_name': ?instance.oldAccountName,
  'new_bank': instance.newBank,
  'new_account_number': instance.newAccountNumber,
  'new_account_name': instance.newAccountName,
  'reason': instance.reason,
  'admin_id': instance.adminId,
  'created_at': instance.createdAt.toIso8601String(),
};

const _$RecipientKindEnumMap = {
  RecipientKind.payout: 'payout',
  RecipientKind.refund: 'refund',
  RecipientKind.damages: 'damages',
};
