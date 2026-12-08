// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'venue.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_VenueContact _$VenueContactFromJson(Map<String, dynamic> json) =>
    _VenueContact(
      venueId: json['venue_id'] as String,
      phone: json['phone'] as String,
      whatsapp: json['whatsapp'] as String?,
    );

Map<String, dynamic> _$VenueContactToJson(_VenueContact instance) =>
    <String, dynamic>{
      'venue_id': instance.venueId,
      'phone': instance.phone,
      'whatsapp': ?instance.whatsapp,
    };

_Room _$RoomFromJson(Map<String, dynamic> json) => _Room(
  id: json['id'] as String,
  venueId: json['venue_id'] as String,
  name: json['name'] as String,
  capacityMin: (json['capacity_min'] as num).toInt(),
  capacityMax: (json['capacity_max'] as num).toInt(),
  hourlyRate: (json['hourly_rate'] as num?)?.toInt() ?? 0,
  minOrderPerPerson: (json['min_order_per_person'] as num?)?.toInt() ?? 0,
  maxDurationHours: (json['max_duration_hours'] as num?)?.toInt() ?? 3,
  facilities:
      (json['facilities'] as List<dynamic>?)
          ?.map((e) => $enumDecode(_$FacilityEnumMap, e))
          .toList() ??
      const [],
  photo: json['photo'] as String?,
  isActive: json['is_active'] as bool? ?? true,
  archivedAt: json['archived_at'] == null
      ? null
      : DateTime.parse(json['archived_at'] as String),
);

Map<String, dynamic> _$RoomToJson(_Room instance) => <String, dynamic>{
  'id': instance.id,
  'venue_id': instance.venueId,
  'name': instance.name,
  'capacity_min': instance.capacityMin,
  'capacity_max': instance.capacityMax,
  'hourly_rate': instance.hourlyRate,
  'min_order_per_person': instance.minOrderPerPerson,
  'max_duration_hours': instance.maxDurationHours,
  'facilities': instance.facilities.map((e) => _$FacilityEnumMap[e]!).toList(),
  'photo': ?instance.photo,
  'is_active': instance.isActive,
  'archived_at': ?instance.archivedAt?.toIso8601String(),
};

const _$FacilityEnumMap = {
  Facility.privateRoom: 'private_room',
  Facility.projector: 'projector',
  Facility.powerOutlet: 'power_outlet',
  Facility.wifi: 'wifi',
  Facility.whiteboard: 'whiteboard',
  Facility.airConditioner: 'air_conditioner',
};

_MenuItem _$MenuItemFromJson(Map<String, dynamic> json) => _MenuItem(
  id: json['id'] as String,
  venueId: json['venue_id'] as String,
  name: json['name'] as String,
  price: (json['price'] as num).toInt(),
  description: json['description'] as String?,
  photo: json['photo'] as String?,
);

Map<String, dynamic> _$MenuItemToJson(_MenuItem instance) => <String, dynamic>{
  'id': instance.id,
  'venue_id': instance.venueId,
  'name': instance.name,
  'price': instance.price,
  'description': ?instance.description,
  'photo': ?instance.photo,
};

_Promo _$PromoFromJson(Map<String, dynamic> json) => _Promo(
  id: json['id'] as String,
  venueId: json['venue_id'] as String,
  name: json['name'] as String,
  startMinute: (json['start_minute'] as num).toInt(),
  endMinute: (json['end_minute'] as num).toInt(),
  weekdays: (json['weekdays'] as List<dynamic>)
      .map((e) => (e as num).toInt())
      .toList(),
  percent: (json['percent'] as num).toInt(),
  minGuests: (json['min_guests'] as num?)?.toInt(),
  roomIds:
      (json['room_ids'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      const [],
  isActive: json['is_active'] as bool? ?? true,
  archivedAt: json['archived_at'] == null
      ? null
      : DateTime.parse(json['archived_at'] as String),
);

Map<String, dynamic> _$PromoToJson(_Promo instance) => <String, dynamic>{
  'id': instance.id,
  'venue_id': instance.venueId,
  'name': instance.name,
  'start_minute': instance.startMinute,
  'end_minute': instance.endMinute,
  'weekdays': instance.weekdays,
  'percent': instance.percent,
  'min_guests': ?instance.minGuests,
  'room_ids': instance.roomIds,
  'is_active': instance.isActive,
  'archived_at': ?instance.archivedAt?.toIso8601String(),
};

_SlotBlock _$SlotBlockFromJson(Map<String, dynamic> json) => _SlotBlock(
  id: json['id'] as String,
  roomId: json['room_id'] as String,
  startsAt: DateTime.parse(json['starts_at'] as String),
  endsAt: DateTime.parse(json['ends_at'] as String),
  reason: json['reason'] as String?,
  weeklyRepeat: json['weekly_repeat'] as bool? ?? false,
);

Map<String, dynamic> _$SlotBlockToJson(_SlotBlock instance) =>
    <String, dynamic>{
      'id': instance.id,
      'room_id': instance.roomId,
      'starts_at': instance.startsAt.toIso8601String(),
      'ends_at': instance.endsAt.toIso8601String(),
      'reason': ?instance.reason,
      'weekly_repeat': instance.weeklyRepeat,
    };

_Venue _$VenueFromJson(Map<String, dynamic> json) => _Venue(
  id: json['id'] as String,
  partnerId: json['partner_id'] as String,
  name: json['name'] as String,
  area: json['area'] as String,
  address: json['address'] as String,
  openMinute: (json['open_minute'] as num).toInt(),
  closeMinute: (json['close_minute'] as num).toInt(),
  closedWeekdays:
      (json['closed_weekdays'] as List<dynamic>?)
          ?.map((e) => (e as num).toInt())
          .toList() ??
      const [],
  description: json['description'] as String?,
  photos:
      (json['photos'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      const [],
  facilities:
      (json['facilities'] as List<dynamic>?)
          ?.map((e) => $enumDecode(_$FacilityEnumMap, e))
          .toList() ??
      const [],
  houseRules: json['house_rules'] as String?,
  priceIncludesTax: json['price_includes_tax'] as bool? ?? false,
  verification:
      $enumDecodeNullable(_$VerificationStatusEnumMap, json['verification']) ??
      VerificationStatus.pending,
  verificationNote: json['verification_note'] as String?,
  verifiedBy: json['verified_by'] as String?,
  verifiedAt: json['verified_at'] == null
      ? null
      : DateTime.parse(json['verified_at'] as String),
  rating: (json['rating'] as num?)?.toDouble() ?? 0,
  ratingCount: (json['rating_count'] as num?)?.toInt() ?? 0,
  createdAt: json['created_at'] == null
      ? null
      : DateTime.parse(json['created_at'] as String),
  archivedAt: json['archived_at'] == null
      ? null
      : DateTime.parse(json['archived_at'] as String),
  archivedBy: json['archived_by'] as String?,
  archiveReason: json['archive_reason'] as String?,
  rooms:
      (json['rooms'] as List<dynamic>?)
          ?.map((e) => Room.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
  menu:
      (json['menu'] as List<dynamic>?)
          ?.map((e) => MenuItem.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
  promos:
      (json['promos'] as List<dynamic>?)
          ?.map((e) => Promo.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
);

Map<String, dynamic> _$VenueToJson(_Venue instance) => <String, dynamic>{
  'id': instance.id,
  'partner_id': instance.partnerId,
  'name': instance.name,
  'area': instance.area,
  'address': instance.address,
  'open_minute': instance.openMinute,
  'close_minute': instance.closeMinute,
  'closed_weekdays': instance.closedWeekdays,
  'description': ?instance.description,
  'photos': instance.photos,
  'facilities': instance.facilities.map((e) => _$FacilityEnumMap[e]!).toList(),
  'house_rules': ?instance.houseRules,
  'price_includes_tax': instance.priceIncludesTax,
  'verification': _$VerificationStatusEnumMap[instance.verification]!,
  'verification_note': ?instance.verificationNote,
  'verified_by': ?instance.verifiedBy,
  'verified_at': ?instance.verifiedAt?.toIso8601String(),
  'rating': instance.rating,
  'rating_count': instance.ratingCount,
  'created_at': ?instance.createdAt?.toIso8601String(),
  'archived_at': ?instance.archivedAt?.toIso8601String(),
  'archived_by': ?instance.archivedBy,
  'archive_reason': ?instance.archiveReason,
  'rooms': instance.rooms.map((e) => e.toJson()).toList(),
  'menu': instance.menu.map((e) => e.toJson()).toList(),
  'promos': instance.promos.map((e) => e.toJson()).toList(),
};

const _$VerificationStatusEnumMap = {
  VerificationStatus.pending: 'pending',
  VerificationStatus.verified: 'verified',
  VerificationStatus.rejected: 'rejected',
};

_VenueReview _$VenueReviewFromJson(Map<String, dynamic> json) => _VenueReview(
  bookingId: json['booking_id'] as String,
  value: (json['value'] as num).toInt(),
  labels:
      (json['labels'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      const [],
  comment: json['comment'] as String?,
  reviewerName: json['reviewer_name'] as String,
  anonymous: json['anonymous'] as bool? ?? false,
  reply: json['reply'] as String?,
  repliedAt: json['replied_at'] == null
      ? null
      : DateTime.parse(json['replied_at'] as String),
  createdAt: DateTime.parse(json['created_at'] as String),
);

Map<String, dynamic> _$VenueReviewToJson(_VenueReview instance) =>
    <String, dynamic>{
      'booking_id': instance.bookingId,
      'value': instance.value,
      'labels': instance.labels,
      'comment': ?instance.comment,
      'reviewer_name': instance.reviewerName,
      'anonymous': instance.anonymous,
      'reply': ?instance.reply,
      'replied_at': ?instance.repliedAt?.toIso8601String(),
      'created_at': instance.createdAt.toIso8601String(),
    };
