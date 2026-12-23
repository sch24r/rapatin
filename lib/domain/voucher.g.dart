// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'voucher.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_Voucher _$VoucherFromJson(Map<String, dynamic> json) => _Voucher(
  id: json['id'] as String,
  code: json['code'] as String,
  name: json['name'] as String,
  kind: $enumDecode(_$VoucherKindEnumMap, json['kind']),
  value: (json['value'] as num).toInt(),
  maxDiscount: (json['max_discount'] as num?)?.toInt(),
  newUsersOnly: json['new_users_only'] as bool? ?? false,
  active: json['active'] as bool? ?? true,
  startsAt: json['starts_at'] == null
      ? null
      : DateTime.parse(json['starts_at'] as String),
  endsAt: json['ends_at'] == null
      ? null
      : DateTime.parse(json['ends_at'] as String),
  useWithinDays: (json['use_within_days'] as num?)?.toInt(),
  minSpend: (json['min_spend'] as num?)?.toInt(),
  quota: (json['quota'] as num?)?.toInt(),
  deletedAt: json['deleted_at'] == null
      ? null
      : DateTime.parse(json['deleted_at'] as String),
);

Map<String, dynamic> _$VoucherToJson(_Voucher instance) => <String, dynamic>{
  'id': instance.id,
  'code': instance.code,
  'name': instance.name,
  'kind': _$VoucherKindEnumMap[instance.kind]!,
  'value': instance.value,
  'max_discount': ?instance.maxDiscount,
  'new_users_only': instance.newUsersOnly,
  'active': instance.active,
  'starts_at': ?instance.startsAt?.toIso8601String(),
  'ends_at': ?instance.endsAt?.toIso8601String(),
  'use_within_days': ?instance.useWithinDays,
  'min_spend': ?instance.minSpend,
  'quota': ?instance.quota,
  'deleted_at': ?instance.deletedAt?.toIso8601String(),
};

const _$VoucherKindEnumMap = {
  VoucherKind.amount: 'amount',
  VoucherKind.percent: 'percent',
};

_VoucherClaim _$VoucherClaimFromJson(Map<String, dynamic> json) =>
    _VoucherClaim(
      voucher: Voucher.fromJson(json['voucher'] as Map<String, dynamic>),
      claimedAt: DateTime.parse(json['claimed_at'] as String),
      bookingCode: json['booking_code'] as String?,
    );

Map<String, dynamic> _$VoucherClaimToJson(_VoucherClaim instance) =>
    <String, dynamic>{
      'voucher': instance.voucher.toJson(),
      'claimed_at': instance.claimedAt.toIso8601String(),
      'booking_code': ?instance.bookingCode,
    };
