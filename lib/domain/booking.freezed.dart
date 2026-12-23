// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'booking.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$Booking {

 String get id; String get code; String get renterId; String get organizationId; String get roomId; String get venueId; String get eventName; DateTime get startsAt; DateTime get endsAt; int get guestCount; int get roomFee; int get minOrderTotal; int get discount; String? get voucherId;/// Potongan voucher (ditanggung Rapatin, payout mitra tak berubah).
 int get voucherDiscount; int get serviceFee; int get uniqueCode; int get totalAmount;/// Total nominal valid yang sudah masuk (ditetapkan admin per bukti).
 int get paidAmount;/// Nominal QRIS sisa yang diterbitkan admin; null = belum diterbitkan.
 int? get topupAmount; DateTime get createdAt; BookingStatus get status; String? get promoId; String? get notes; RejectReason? get rejectReason; DateTime? get acceptedAt; DateTime get responseDeadline; DateTime? get paymentDeadline;/// Sisa waktu bayar (detik) yang dibekukan saat bukti menunggu verifikasi.
 int? get paymentPausedRemainingSeconds; DateTime? get reuploadDeadline; int get reuploadCount; DateTime? get paidAt; DateTime? get cancelDeadline; DateTime? get checkedInAt; DateTime? get completedAt; int get rescheduleCount; CancelledBy? get cancelledBy; String? get cancelReason; DateTime? get cancelledAt;/// Versi QRIS yang dikunci saat booking dibuat. `null` = data lama (QRIS aktif).
 String? get qrisVersionId;
/// Create a copy of Booking
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BookingCopyWith<Booking> get copyWith => _$BookingCopyWithImpl<Booking>(this as Booking, _$identity);

  /// Serializes this Booking to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as Booking;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Booking&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.code, _this.code) || other.code == _this.code)&&(identical(other.renterId, _this.renterId) || other.renterId == _this.renterId)&&(identical(other.organizationId, _this.organizationId) || other.organizationId == _this.organizationId)&&(identical(other.roomId, _this.roomId) || other.roomId == _this.roomId)&&(identical(other.venueId, _this.venueId) || other.venueId == _this.venueId)&&(identical(other.eventName, _this.eventName) || other.eventName == _this.eventName)&&(identical(other.startsAt, _this.startsAt) || other.startsAt == _this.startsAt)&&(identical(other.endsAt, _this.endsAt) || other.endsAt == _this.endsAt)&&(identical(other.guestCount, _this.guestCount) || other.guestCount == _this.guestCount)&&(identical(other.roomFee, _this.roomFee) || other.roomFee == _this.roomFee)&&(identical(other.minOrderTotal, _this.minOrderTotal) || other.minOrderTotal == _this.minOrderTotal)&&(identical(other.discount, _this.discount) || other.discount == _this.discount)&&(identical(other.voucherId, _this.voucherId) || other.voucherId == _this.voucherId)&&(identical(other.voucherDiscount, _this.voucherDiscount) || other.voucherDiscount == _this.voucherDiscount)&&(identical(other.serviceFee, _this.serviceFee) || other.serviceFee == _this.serviceFee)&&(identical(other.uniqueCode, _this.uniqueCode) || other.uniqueCode == _this.uniqueCode)&&(identical(other.totalAmount, _this.totalAmount) || other.totalAmount == _this.totalAmount)&&(identical(other.paidAmount, _this.paidAmount) || other.paidAmount == _this.paidAmount)&&(identical(other.topupAmount, _this.topupAmount) || other.topupAmount == _this.topupAmount)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.promoId, _this.promoId) || other.promoId == _this.promoId)&&(identical(other.notes, _this.notes) || other.notes == _this.notes)&&(identical(other.rejectReason, _this.rejectReason) || other.rejectReason == _this.rejectReason)&&(identical(other.acceptedAt, _this.acceptedAt) || other.acceptedAt == _this.acceptedAt)&&(identical(other.responseDeadline, _this.responseDeadline) || other.responseDeadline == _this.responseDeadline)&&(identical(other.paymentDeadline, _this.paymentDeadline) || other.paymentDeadline == _this.paymentDeadline)&&(identical(other.paymentPausedRemainingSeconds, _this.paymentPausedRemainingSeconds) || other.paymentPausedRemainingSeconds == _this.paymentPausedRemainingSeconds)&&(identical(other.reuploadDeadline, _this.reuploadDeadline) || other.reuploadDeadline == _this.reuploadDeadline)&&(identical(other.reuploadCount, _this.reuploadCount) || other.reuploadCount == _this.reuploadCount)&&(identical(other.paidAt, _this.paidAt) || other.paidAt == _this.paidAt)&&(identical(other.cancelDeadline, _this.cancelDeadline) || other.cancelDeadline == _this.cancelDeadline)&&(identical(other.checkedInAt, _this.checkedInAt) || other.checkedInAt == _this.checkedInAt)&&(identical(other.completedAt, _this.completedAt) || other.completedAt == _this.completedAt)&&(identical(other.rescheduleCount, _this.rescheduleCount) || other.rescheduleCount == _this.rescheduleCount)&&(identical(other.cancelledBy, _this.cancelledBy) || other.cancelledBy == _this.cancelledBy)&&(identical(other.cancelReason, _this.cancelReason) || other.cancelReason == _this.cancelReason)&&(identical(other.cancelledAt, _this.cancelledAt) || other.cancelledAt == _this.cancelledAt)&&(identical(other.qrisVersionId, _this.qrisVersionId) || other.qrisVersionId == _this.qrisVersionId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as Booking;
  return Object.hashAll([runtimeType,_this.id,_this.code,_this.renterId,_this.organizationId,_this.roomId,_this.venueId,_this.eventName,_this.startsAt,_this.endsAt,_this.guestCount,_this.roomFee,_this.minOrderTotal,_this.discount,_this.voucherId,_this.voucherDiscount,_this.serviceFee,_this.uniqueCode,_this.totalAmount,_this.paidAmount,_this.topupAmount,_this.createdAt,_this.status,_this.promoId,_this.notes,_this.rejectReason,_this.acceptedAt,_this.responseDeadline,_this.paymentDeadline,_this.paymentPausedRemainingSeconds,_this.reuploadDeadline,_this.reuploadCount,_this.paidAt,_this.cancelDeadline,_this.checkedInAt,_this.completedAt,_this.rescheduleCount,_this.cancelledBy,_this.cancelReason,_this.cancelledAt,_this.qrisVersionId]);
}

@override
String toString() {
  final _this = this as Booking;
  return 'Booking(id: ${_this.id}, code: ${_this.code}, renterId: ${_this.renterId}, organizationId: ${_this.organizationId}, roomId: ${_this.roomId}, venueId: ${_this.venueId}, eventName: ${_this.eventName}, startsAt: ${_this.startsAt}, endsAt: ${_this.endsAt}, guestCount: ${_this.guestCount}, roomFee: ${_this.roomFee}, minOrderTotal: ${_this.minOrderTotal}, discount: ${_this.discount}, voucherId: ${_this.voucherId}, voucherDiscount: ${_this.voucherDiscount}, serviceFee: ${_this.serviceFee}, uniqueCode: ${_this.uniqueCode}, totalAmount: ${_this.totalAmount}, paidAmount: ${_this.paidAmount}, topupAmount: ${_this.topupAmount}, createdAt: ${_this.createdAt}, status: ${_this.status}, promoId: ${_this.promoId}, notes: ${_this.notes}, rejectReason: ${_this.rejectReason}, acceptedAt: ${_this.acceptedAt}, responseDeadline: ${_this.responseDeadline}, paymentDeadline: ${_this.paymentDeadline}, paymentPausedRemainingSeconds: ${_this.paymentPausedRemainingSeconds}, reuploadDeadline: ${_this.reuploadDeadline}, reuploadCount: ${_this.reuploadCount}, paidAt: ${_this.paidAt}, cancelDeadline: ${_this.cancelDeadline}, checkedInAt: ${_this.checkedInAt}, completedAt: ${_this.completedAt}, rescheduleCount: ${_this.rescheduleCount}, cancelledBy: ${_this.cancelledBy}, cancelReason: ${_this.cancelReason}, cancelledAt: ${_this.cancelledAt}, qrisVersionId: ${_this.qrisVersionId})';
}


}

/// @nodoc
abstract mixin class $BookingCopyWith<$Res>  {
  factory $BookingCopyWith(Booking value, $Res Function(Booking) _then) = _$BookingCopyWithImpl;
@useResult
$Res call({
 String id, String code, String renterId, String organizationId, String roomId, String venueId, String eventName, DateTime startsAt, DateTime endsAt, int guestCount, int roomFee, int minOrderTotal, int discount, String? voucherId, int voucherDiscount, int serviceFee, int uniqueCode, int totalAmount, int paidAmount, int? topupAmount, DateTime createdAt, BookingStatus status, String? promoId, String? notes, RejectReason? rejectReason, DateTime? acceptedAt, DateTime responseDeadline, DateTime? paymentDeadline, int? paymentPausedRemainingSeconds, DateTime? reuploadDeadline, int reuploadCount, DateTime? paidAt, DateTime? cancelDeadline, DateTime? checkedInAt, DateTime? completedAt, int rescheduleCount, CancelledBy? cancelledBy, String? cancelReason, DateTime? cancelledAt, String? qrisVersionId
});




}
/// @nodoc
class _$BookingCopyWithImpl<$Res>
    implements $BookingCopyWith<$Res> {
  _$BookingCopyWithImpl(this._self, this._then);

  final Booking _self;
  final $Res Function(Booking) _then;

/// Create a copy of Booking
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? code = null,Object? renterId = null,Object? organizationId = null,Object? roomId = null,Object? venueId = null,Object? eventName = null,Object? startsAt = null,Object? endsAt = null,Object? guestCount = null,Object? roomFee = null,Object? minOrderTotal = null,Object? discount = null,Object? voucherId = freezed,Object? voucherDiscount = null,Object? serviceFee = null,Object? uniqueCode = null,Object? totalAmount = null,Object? paidAmount = null,Object? topupAmount = freezed,Object? createdAt = null,Object? status = null,Object? promoId = freezed,Object? notes = freezed,Object? rejectReason = freezed,Object? acceptedAt = freezed,Object? responseDeadline = null,Object? paymentDeadline = freezed,Object? paymentPausedRemainingSeconds = freezed,Object? reuploadDeadline = freezed,Object? reuploadCount = null,Object? paidAt = freezed,Object? cancelDeadline = freezed,Object? checkedInAt = freezed,Object? completedAt = freezed,Object? rescheduleCount = null,Object? cancelledBy = freezed,Object? cancelReason = freezed,Object? cancelledAt = freezed,Object? qrisVersionId = freezed,}) {
  return _then(Booking(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String,renterId: null == renterId ? _self.renterId : renterId // ignore: cast_nullable_to_non_nullable
as String,organizationId: null == organizationId ? _self.organizationId : organizationId // ignore: cast_nullable_to_non_nullable
as String,roomId: null == roomId ? _self.roomId : roomId // ignore: cast_nullable_to_non_nullable
as String,venueId: null == venueId ? _self.venueId : venueId // ignore: cast_nullable_to_non_nullable
as String,eventName: null == eventName ? _self.eventName : eventName // ignore: cast_nullable_to_non_nullable
as String,startsAt: null == startsAt ? _self.startsAt : startsAt // ignore: cast_nullable_to_non_nullable
as DateTime,endsAt: null == endsAt ? _self.endsAt : endsAt // ignore: cast_nullable_to_non_nullable
as DateTime,guestCount: null == guestCount ? _self.guestCount : guestCount // ignore: cast_nullable_to_non_nullable
as int,roomFee: null == roomFee ? _self.roomFee : roomFee // ignore: cast_nullable_to_non_nullable
as int,minOrderTotal: null == minOrderTotal ? _self.minOrderTotal : minOrderTotal // ignore: cast_nullable_to_non_nullable
as int,discount: null == discount ? _self.discount : discount // ignore: cast_nullable_to_non_nullable
as int,voucherId: freezed == voucherId ? _self.voucherId : voucherId // ignore: cast_nullable_to_non_nullable
as String?,voucherDiscount: null == voucherDiscount ? _self.voucherDiscount : voucherDiscount // ignore: cast_nullable_to_non_nullable
as int,serviceFee: null == serviceFee ? _self.serviceFee : serviceFee // ignore: cast_nullable_to_non_nullable
as int,uniqueCode: null == uniqueCode ? _self.uniqueCode : uniqueCode // ignore: cast_nullable_to_non_nullable
as int,totalAmount: null == totalAmount ? _self.totalAmount : totalAmount // ignore: cast_nullable_to_non_nullable
as int,paidAmount: null == paidAmount ? _self.paidAmount : paidAmount // ignore: cast_nullable_to_non_nullable
as int,topupAmount: freezed == topupAmount ? _self.topupAmount : topupAmount // ignore: cast_nullable_to_non_nullable
as int?,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as BookingStatus,promoId: freezed == promoId ? _self.promoId : promoId // ignore: cast_nullable_to_non_nullable
as String?,notes: freezed == notes ? _self.notes : notes // ignore: cast_nullable_to_non_nullable
as String?,rejectReason: freezed == rejectReason ? _self.rejectReason : rejectReason // ignore: cast_nullable_to_non_nullable
as RejectReason?,acceptedAt: freezed == acceptedAt ? _self.acceptedAt : acceptedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,responseDeadline: null == responseDeadline ? _self.responseDeadline : responseDeadline // ignore: cast_nullable_to_non_nullable
as DateTime,paymentDeadline: freezed == paymentDeadline ? _self.paymentDeadline : paymentDeadline // ignore: cast_nullable_to_non_nullable
as DateTime?,paymentPausedRemainingSeconds: freezed == paymentPausedRemainingSeconds ? _self.paymentPausedRemainingSeconds : paymentPausedRemainingSeconds // ignore: cast_nullable_to_non_nullable
as int?,reuploadDeadline: freezed == reuploadDeadline ? _self.reuploadDeadline : reuploadDeadline // ignore: cast_nullable_to_non_nullable
as DateTime?,reuploadCount: null == reuploadCount ? _self.reuploadCount : reuploadCount // ignore: cast_nullable_to_non_nullable
as int,paidAt: freezed == paidAt ? _self.paidAt : paidAt // ignore: cast_nullable_to_non_nullable
as DateTime?,cancelDeadline: freezed == cancelDeadline ? _self.cancelDeadline : cancelDeadline // ignore: cast_nullable_to_non_nullable
as DateTime?,checkedInAt: freezed == checkedInAt ? _self.checkedInAt : checkedInAt // ignore: cast_nullable_to_non_nullable
as DateTime?,completedAt: freezed == completedAt ? _self.completedAt : completedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,rescheduleCount: null == rescheduleCount ? _self.rescheduleCount : rescheduleCount // ignore: cast_nullable_to_non_nullable
as int,cancelledBy: freezed == cancelledBy ? _self.cancelledBy : cancelledBy // ignore: cast_nullable_to_non_nullable
as CancelledBy?,cancelReason: freezed == cancelReason ? _self.cancelReason : cancelReason // ignore: cast_nullable_to_non_nullable
as String?,cancelledAt: freezed == cancelledAt ? _self.cancelledAt : cancelledAt // ignore: cast_nullable_to_non_nullable
as DateTime?,qrisVersionId: freezed == qrisVersionId ? _self.qrisVersionId : qrisVersionId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [Booking].
extension BookingPatterns on Booking {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Booking value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Booking() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Booking value)  $default,){
final _that = this;
switch (_that) {
case _Booking():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Booking value)?  $default,){
final _that = this;
switch (_that) {
case _Booking() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String code,  String renterId,  String organizationId,  String roomId,  String venueId,  String eventName,  DateTime startsAt,  DateTime endsAt,  int guestCount,  int roomFee,  int minOrderTotal,  int discount,  String? voucherId,  int voucherDiscount,  int serviceFee,  int uniqueCode,  int totalAmount,  int paidAmount,  int? topupAmount,  DateTime createdAt,  BookingStatus status,  String? promoId,  String? notes,  RejectReason? rejectReason,  DateTime? acceptedAt,  DateTime responseDeadline,  DateTime? paymentDeadline,  int? paymentPausedRemainingSeconds,  DateTime? reuploadDeadline,  int reuploadCount,  DateTime? paidAt,  DateTime? cancelDeadline,  DateTime? checkedInAt,  DateTime? completedAt,  int rescheduleCount,  CancelledBy? cancelledBy,  String? cancelReason,  DateTime? cancelledAt,  String? qrisVersionId)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Booking() when $default != null:
return $default(_that.id,_that.code,_that.renterId,_that.organizationId,_that.roomId,_that.venueId,_that.eventName,_that.startsAt,_that.endsAt,_that.guestCount,_that.roomFee,_that.minOrderTotal,_that.discount,_that.voucherId,_that.voucherDiscount,_that.serviceFee,_that.uniqueCode,_that.totalAmount,_that.paidAmount,_that.topupAmount,_that.createdAt,_that.status,_that.promoId,_that.notes,_that.rejectReason,_that.acceptedAt,_that.responseDeadline,_that.paymentDeadline,_that.paymentPausedRemainingSeconds,_that.reuploadDeadline,_that.reuploadCount,_that.paidAt,_that.cancelDeadline,_that.checkedInAt,_that.completedAt,_that.rescheduleCount,_that.cancelledBy,_that.cancelReason,_that.cancelledAt,_that.qrisVersionId);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String code,  String renterId,  String organizationId,  String roomId,  String venueId,  String eventName,  DateTime startsAt,  DateTime endsAt,  int guestCount,  int roomFee,  int minOrderTotal,  int discount,  String? voucherId,  int voucherDiscount,  int serviceFee,  int uniqueCode,  int totalAmount,  int paidAmount,  int? topupAmount,  DateTime createdAt,  BookingStatus status,  String? promoId,  String? notes,  RejectReason? rejectReason,  DateTime? acceptedAt,  DateTime responseDeadline,  DateTime? paymentDeadline,  int? paymentPausedRemainingSeconds,  DateTime? reuploadDeadline,  int reuploadCount,  DateTime? paidAt,  DateTime? cancelDeadline,  DateTime? checkedInAt,  DateTime? completedAt,  int rescheduleCount,  CancelledBy? cancelledBy,  String? cancelReason,  DateTime? cancelledAt,  String? qrisVersionId)  $default,) {final _that = this;
switch (_that) {
case _Booking():
return $default(_that.id,_that.code,_that.renterId,_that.organizationId,_that.roomId,_that.venueId,_that.eventName,_that.startsAt,_that.endsAt,_that.guestCount,_that.roomFee,_that.minOrderTotal,_that.discount,_that.voucherId,_that.voucherDiscount,_that.serviceFee,_that.uniqueCode,_that.totalAmount,_that.paidAmount,_that.topupAmount,_that.createdAt,_that.status,_that.promoId,_that.notes,_that.rejectReason,_that.acceptedAt,_that.responseDeadline,_that.paymentDeadline,_that.paymentPausedRemainingSeconds,_that.reuploadDeadline,_that.reuploadCount,_that.paidAt,_that.cancelDeadline,_that.checkedInAt,_that.completedAt,_that.rescheduleCount,_that.cancelledBy,_that.cancelReason,_that.cancelledAt,_that.qrisVersionId);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String code,  String renterId,  String organizationId,  String roomId,  String venueId,  String eventName,  DateTime startsAt,  DateTime endsAt,  int guestCount,  int roomFee,  int minOrderTotal,  int discount,  String? voucherId,  int voucherDiscount,  int serviceFee,  int uniqueCode,  int totalAmount,  int paidAmount,  int? topupAmount,  DateTime createdAt,  BookingStatus status,  String? promoId,  String? notes,  RejectReason? rejectReason,  DateTime? acceptedAt,  DateTime responseDeadline,  DateTime? paymentDeadline,  int? paymentPausedRemainingSeconds,  DateTime? reuploadDeadline,  int reuploadCount,  DateTime? paidAt,  DateTime? cancelDeadline,  DateTime? checkedInAt,  DateTime? completedAt,  int rescheduleCount,  CancelledBy? cancelledBy,  String? cancelReason,  DateTime? cancelledAt,  String? qrisVersionId)?  $default,) {final _that = this;
switch (_that) {
case _Booking() when $default != null:
return $default(_that.id,_that.code,_that.renterId,_that.organizationId,_that.roomId,_that.venueId,_that.eventName,_that.startsAt,_that.endsAt,_that.guestCount,_that.roomFee,_that.minOrderTotal,_that.discount,_that.voucherId,_that.voucherDiscount,_that.serviceFee,_that.uniqueCode,_that.totalAmount,_that.paidAmount,_that.topupAmount,_that.createdAt,_that.status,_that.promoId,_that.notes,_that.rejectReason,_that.acceptedAt,_that.responseDeadline,_that.paymentDeadline,_that.paymentPausedRemainingSeconds,_that.reuploadDeadline,_that.reuploadCount,_that.paidAt,_that.cancelDeadline,_that.checkedInAt,_that.completedAt,_that.rescheduleCount,_that.cancelledBy,_that.cancelReason,_that.cancelledAt,_that.qrisVersionId);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Booking extends Booking {
  const _Booking({required this.id, required this.code, required this.renterId, required this.organizationId, required this.roomId, required this.venueId, required this.eventName, required this.startsAt, required this.endsAt, required this.guestCount, required this.roomFee, required this.minOrderTotal, this.discount = 0, this.voucherId, this.voucherDiscount = 0, this.serviceFee = 3000, this.uniqueCode = 0, required this.totalAmount, this.paidAmount = 0, this.topupAmount, required this.createdAt, this.status = BookingStatus.pendingConfirmation, this.promoId, this.notes, this.rejectReason, this.acceptedAt, required this.responseDeadline, this.paymentDeadline, this.paymentPausedRemainingSeconds, this.reuploadDeadline, this.reuploadCount = 0, this.paidAt, this.cancelDeadline, this.checkedInAt, this.completedAt, this.rescheduleCount = 0, this.cancelledBy, this.cancelReason, this.cancelledAt, this.qrisVersionId}): super._();
  factory _Booking.fromJson(Map<String, dynamic> json) => _$BookingFromJson(json);

@override final  String id;
@override final  String code;
@override final  String renterId;
@override final  String organizationId;
@override final  String roomId;
@override final  String venueId;
@override final  String eventName;
@override final  DateTime startsAt;
@override final  DateTime endsAt;
@override final  int guestCount;
@override final  int roomFee;
@override final  int minOrderTotal;
@override@JsonKey() final  int discount;
@override final  String? voucherId;
/// Potongan voucher (ditanggung Rapatin, payout mitra tak berubah).
@override@JsonKey() final  int voucherDiscount;
@override@JsonKey() final  int serviceFee;
@override@JsonKey() final  int uniqueCode;
@override final  int totalAmount;
/// Total nominal valid yang sudah masuk (ditetapkan admin per bukti).
@override@JsonKey() final  int paidAmount;
/// Nominal QRIS sisa yang diterbitkan admin; null = belum diterbitkan.
@override final  int? topupAmount;
@override final  DateTime createdAt;
@override@JsonKey() final  BookingStatus status;
@override final  String? promoId;
@override final  String? notes;
@override final  RejectReason? rejectReason;
@override final  DateTime? acceptedAt;
@override final  DateTime responseDeadline;
@override final  DateTime? paymentDeadline;
/// Sisa waktu bayar (detik) yang dibekukan saat bukti menunggu verifikasi.
@override final  int? paymentPausedRemainingSeconds;
@override final  DateTime? reuploadDeadline;
@override@JsonKey() final  int reuploadCount;
@override final  DateTime? paidAt;
@override final  DateTime? cancelDeadline;
@override final  DateTime? checkedInAt;
@override final  DateTime? completedAt;
@override@JsonKey() final  int rescheduleCount;
@override final  CancelledBy? cancelledBy;
@override final  String? cancelReason;
@override final  DateTime? cancelledAt;
/// Versi QRIS yang dikunci saat booking dibuat. `null` = data lama (QRIS aktif).
@override final  String? qrisVersionId;

/// Create a copy of Booking
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BookingCopyWith<_Booking> get copyWith => __$BookingCopyWithImpl<_Booking>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$BookingToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Booking&&(identical(other.id, id) || other.id == id)&&(identical(other.code, code) || other.code == code)&&(identical(other.renterId, renterId) || other.renterId == renterId)&&(identical(other.organizationId, organizationId) || other.organizationId == organizationId)&&(identical(other.roomId, roomId) || other.roomId == roomId)&&(identical(other.venueId, venueId) || other.venueId == venueId)&&(identical(other.eventName, eventName) || other.eventName == eventName)&&(identical(other.startsAt, startsAt) || other.startsAt == startsAt)&&(identical(other.endsAt, endsAt) || other.endsAt == endsAt)&&(identical(other.guestCount, guestCount) || other.guestCount == guestCount)&&(identical(other.roomFee, roomFee) || other.roomFee == roomFee)&&(identical(other.minOrderTotal, minOrderTotal) || other.minOrderTotal == minOrderTotal)&&(identical(other.discount, discount) || other.discount == discount)&&(identical(other.voucherId, voucherId) || other.voucherId == voucherId)&&(identical(other.voucherDiscount, voucherDiscount) || other.voucherDiscount == voucherDiscount)&&(identical(other.serviceFee, serviceFee) || other.serviceFee == serviceFee)&&(identical(other.uniqueCode, uniqueCode) || other.uniqueCode == uniqueCode)&&(identical(other.totalAmount, totalAmount) || other.totalAmount == totalAmount)&&(identical(other.paidAmount, paidAmount) || other.paidAmount == paidAmount)&&(identical(other.topupAmount, topupAmount) || other.topupAmount == topupAmount)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.status, status) || other.status == status)&&(identical(other.promoId, promoId) || other.promoId == promoId)&&(identical(other.notes, notes) || other.notes == notes)&&(identical(other.rejectReason, rejectReason) || other.rejectReason == rejectReason)&&(identical(other.acceptedAt, acceptedAt) || other.acceptedAt == acceptedAt)&&(identical(other.responseDeadline, responseDeadline) || other.responseDeadline == responseDeadline)&&(identical(other.paymentDeadline, paymentDeadline) || other.paymentDeadline == paymentDeadline)&&(identical(other.paymentPausedRemainingSeconds, paymentPausedRemainingSeconds) || other.paymentPausedRemainingSeconds == paymentPausedRemainingSeconds)&&(identical(other.reuploadDeadline, reuploadDeadline) || other.reuploadDeadline == reuploadDeadline)&&(identical(other.reuploadCount, reuploadCount) || other.reuploadCount == reuploadCount)&&(identical(other.paidAt, paidAt) || other.paidAt == paidAt)&&(identical(other.cancelDeadline, cancelDeadline) || other.cancelDeadline == cancelDeadline)&&(identical(other.checkedInAt, checkedInAt) || other.checkedInAt == checkedInAt)&&(identical(other.completedAt, completedAt) || other.completedAt == completedAt)&&(identical(other.rescheduleCount, rescheduleCount) || other.rescheduleCount == rescheduleCount)&&(identical(other.cancelledBy, cancelledBy) || other.cancelledBy == cancelledBy)&&(identical(other.cancelReason, cancelReason) || other.cancelReason == cancelReason)&&(identical(other.cancelledAt, cancelledAt) || other.cancelledAt == cancelledAt)&&(identical(other.qrisVersionId, qrisVersionId) || other.qrisVersionId == qrisVersionId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hashAll([runtimeType,id,code,renterId,organizationId,roomId,venueId,eventName,startsAt,endsAt,guestCount,roomFee,minOrderTotal,discount,voucherId,voucherDiscount,serviceFee,uniqueCode,totalAmount,paidAmount,topupAmount,createdAt,status,promoId,notes,rejectReason,acceptedAt,responseDeadline,paymentDeadline,paymentPausedRemainingSeconds,reuploadDeadline,reuploadCount,paidAt,cancelDeadline,checkedInAt,completedAt,rescheduleCount,cancelledBy,cancelReason,cancelledAt,qrisVersionId]);
}

@override
String toString() {
    return 'Booking(id: $id, code: $code, renterId: $renterId, organizationId: $organizationId, roomId: $roomId, venueId: $venueId, eventName: $eventName, startsAt: $startsAt, endsAt: $endsAt, guestCount: $guestCount, roomFee: $roomFee, minOrderTotal: $minOrderTotal, discount: $discount, voucherId: $voucherId, voucherDiscount: $voucherDiscount, serviceFee: $serviceFee, uniqueCode: $uniqueCode, totalAmount: $totalAmount, paidAmount: $paidAmount, topupAmount: $topupAmount, createdAt: $createdAt, status: $status, promoId: $promoId, notes: $notes, rejectReason: $rejectReason, acceptedAt: $acceptedAt, responseDeadline: $responseDeadline, paymentDeadline: $paymentDeadline, paymentPausedRemainingSeconds: $paymentPausedRemainingSeconds, reuploadDeadline: $reuploadDeadline, reuploadCount: $reuploadCount, paidAt: $paidAt, cancelDeadline: $cancelDeadline, checkedInAt: $checkedInAt, completedAt: $completedAt, rescheduleCount: $rescheduleCount, cancelledBy: $cancelledBy, cancelReason: $cancelReason, cancelledAt: $cancelledAt, qrisVersionId: $qrisVersionId)';
}


}

/// @nodoc
abstract mixin class _$BookingCopyWith<$Res> implements $BookingCopyWith<$Res> {
  factory _$BookingCopyWith(_Booking value, $Res Function(_Booking) _then) = __$BookingCopyWithImpl;
@override @useResult
$Res call({
 String id, String code, String renterId, String organizationId, String roomId, String venueId, String eventName, DateTime startsAt, DateTime endsAt, int guestCount, int roomFee, int minOrderTotal, int discount, String? voucherId, int voucherDiscount, int serviceFee, int uniqueCode, int totalAmount, int paidAmount, int? topupAmount, DateTime createdAt, BookingStatus status, String? promoId, String? notes, RejectReason? rejectReason, DateTime? acceptedAt, DateTime responseDeadline, DateTime? paymentDeadline, int? paymentPausedRemainingSeconds, DateTime? reuploadDeadline, int reuploadCount, DateTime? paidAt, DateTime? cancelDeadline, DateTime? checkedInAt, DateTime? completedAt, int rescheduleCount, CancelledBy? cancelledBy, String? cancelReason, DateTime? cancelledAt, String? qrisVersionId
});




}
/// @nodoc
class __$BookingCopyWithImpl<$Res>
    implements _$BookingCopyWith<$Res> {
  __$BookingCopyWithImpl(this._self, this._then);

  final _Booking _self;
  final $Res Function(_Booking) _then;

/// Create a copy of Booking
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? code = null,Object? renterId = null,Object? organizationId = null,Object? roomId = null,Object? venueId = null,Object? eventName = null,Object? startsAt = null,Object? endsAt = null,Object? guestCount = null,Object? roomFee = null,Object? minOrderTotal = null,Object? discount = null,Object? voucherId = freezed,Object? voucherDiscount = null,Object? serviceFee = null,Object? uniqueCode = null,Object? totalAmount = null,Object? paidAmount = null,Object? topupAmount = freezed,Object? createdAt = null,Object? status = null,Object? promoId = freezed,Object? notes = freezed,Object? rejectReason = freezed,Object? acceptedAt = freezed,Object? responseDeadline = null,Object? paymentDeadline = freezed,Object? paymentPausedRemainingSeconds = freezed,Object? reuploadDeadline = freezed,Object? reuploadCount = null,Object? paidAt = freezed,Object? cancelDeadline = freezed,Object? checkedInAt = freezed,Object? completedAt = freezed,Object? rescheduleCount = null,Object? cancelledBy = freezed,Object? cancelReason = freezed,Object? cancelledAt = freezed,Object? qrisVersionId = freezed,}) {
  return _then(_Booking(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String,renterId: null == renterId ? _self.renterId : renterId // ignore: cast_nullable_to_non_nullable
as String,organizationId: null == organizationId ? _self.organizationId : organizationId // ignore: cast_nullable_to_non_nullable
as String,roomId: null == roomId ? _self.roomId : roomId // ignore: cast_nullable_to_non_nullable
as String,venueId: null == venueId ? _self.venueId : venueId // ignore: cast_nullable_to_non_nullable
as String,eventName: null == eventName ? _self.eventName : eventName // ignore: cast_nullable_to_non_nullable
as String,startsAt: null == startsAt ? _self.startsAt : startsAt // ignore: cast_nullable_to_non_nullable
as DateTime,endsAt: null == endsAt ? _self.endsAt : endsAt // ignore: cast_nullable_to_non_nullable
as DateTime,guestCount: null == guestCount ? _self.guestCount : guestCount // ignore: cast_nullable_to_non_nullable
as int,roomFee: null == roomFee ? _self.roomFee : roomFee // ignore: cast_nullable_to_non_nullable
as int,minOrderTotal: null == minOrderTotal ? _self.minOrderTotal : minOrderTotal // ignore: cast_nullable_to_non_nullable
as int,discount: null == discount ? _self.discount : discount // ignore: cast_nullable_to_non_nullable
as int,voucherId: freezed == voucherId ? _self.voucherId : voucherId // ignore: cast_nullable_to_non_nullable
as String?,voucherDiscount: null == voucherDiscount ? _self.voucherDiscount : voucherDiscount // ignore: cast_nullable_to_non_nullable
as int,serviceFee: null == serviceFee ? _self.serviceFee : serviceFee // ignore: cast_nullable_to_non_nullable
as int,uniqueCode: null == uniqueCode ? _self.uniqueCode : uniqueCode // ignore: cast_nullable_to_non_nullable
as int,totalAmount: null == totalAmount ? _self.totalAmount : totalAmount // ignore: cast_nullable_to_non_nullable
as int,paidAmount: null == paidAmount ? _self.paidAmount : paidAmount // ignore: cast_nullable_to_non_nullable
as int,topupAmount: freezed == topupAmount ? _self.topupAmount : topupAmount // ignore: cast_nullable_to_non_nullable
as int?,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as BookingStatus,promoId: freezed == promoId ? _self.promoId : promoId // ignore: cast_nullable_to_non_nullable
as String?,notes: freezed == notes ? _self.notes : notes // ignore: cast_nullable_to_non_nullable
as String?,rejectReason: freezed == rejectReason ? _self.rejectReason : rejectReason // ignore: cast_nullable_to_non_nullable
as RejectReason?,acceptedAt: freezed == acceptedAt ? _self.acceptedAt : acceptedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,responseDeadline: null == responseDeadline ? _self.responseDeadline : responseDeadline // ignore: cast_nullable_to_non_nullable
as DateTime,paymentDeadline: freezed == paymentDeadline ? _self.paymentDeadline : paymentDeadline // ignore: cast_nullable_to_non_nullable
as DateTime?,paymentPausedRemainingSeconds: freezed == paymentPausedRemainingSeconds ? _self.paymentPausedRemainingSeconds : paymentPausedRemainingSeconds // ignore: cast_nullable_to_non_nullable
as int?,reuploadDeadline: freezed == reuploadDeadline ? _self.reuploadDeadline : reuploadDeadline // ignore: cast_nullable_to_non_nullable
as DateTime?,reuploadCount: null == reuploadCount ? _self.reuploadCount : reuploadCount // ignore: cast_nullable_to_non_nullable
as int,paidAt: freezed == paidAt ? _self.paidAt : paidAt // ignore: cast_nullable_to_non_nullable
as DateTime?,cancelDeadline: freezed == cancelDeadline ? _self.cancelDeadline : cancelDeadline // ignore: cast_nullable_to_non_nullable
as DateTime?,checkedInAt: freezed == checkedInAt ? _self.checkedInAt : checkedInAt // ignore: cast_nullable_to_non_nullable
as DateTime?,completedAt: freezed == completedAt ? _self.completedAt : completedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,rescheduleCount: null == rescheduleCount ? _self.rescheduleCount : rescheduleCount // ignore: cast_nullable_to_non_nullable
as int,cancelledBy: freezed == cancelledBy ? _self.cancelledBy : cancelledBy // ignore: cast_nullable_to_non_nullable
as CancelledBy?,cancelReason: freezed == cancelReason ? _self.cancelReason : cancelReason // ignore: cast_nullable_to_non_nullable
as String?,cancelledAt: freezed == cancelledAt ? _self.cancelledAt : cancelledAt // ignore: cast_nullable_to_non_nullable
as DateTime?,qrisVersionId: freezed == qrisVersionId ? _self.qrisVersionId : qrisVersionId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$Payment {

 String get id; String get bookingId; String get proofPath; String get proofHash;/// Nominal yang ditetapkan admin saat verifikasi (null sampai diverifikasi).
 int? get confirmedAmount; String get senderBank; String get senderAccountName; PaymentStatus get status; String? get rejectReason; String? get adminId; DateTime get uploadedAt; DateTime? get verifiedAt;/// Terisi bila pembayaran ini untuk ganti rugi sengketa (bukan booking).
 String? get disputeId;/// Versi QRIS yang dipakai transaksi ini saat bukti diunggah.
 String? get qrisVersionId;
/// Create a copy of Payment
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PaymentCopyWith<Payment> get copyWith => _$PaymentCopyWithImpl<Payment>(this as Payment, _$identity);

  /// Serializes this Payment to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as Payment;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Payment&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.bookingId, _this.bookingId) || other.bookingId == _this.bookingId)&&(identical(other.proofPath, _this.proofPath) || other.proofPath == _this.proofPath)&&(identical(other.proofHash, _this.proofHash) || other.proofHash == _this.proofHash)&&(identical(other.confirmedAmount, _this.confirmedAmount) || other.confirmedAmount == _this.confirmedAmount)&&(identical(other.senderBank, _this.senderBank) || other.senderBank == _this.senderBank)&&(identical(other.senderAccountName, _this.senderAccountName) || other.senderAccountName == _this.senderAccountName)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.rejectReason, _this.rejectReason) || other.rejectReason == _this.rejectReason)&&(identical(other.adminId, _this.adminId) || other.adminId == _this.adminId)&&(identical(other.uploadedAt, _this.uploadedAt) || other.uploadedAt == _this.uploadedAt)&&(identical(other.verifiedAt, _this.verifiedAt) || other.verifiedAt == _this.verifiedAt)&&(identical(other.disputeId, _this.disputeId) || other.disputeId == _this.disputeId)&&(identical(other.qrisVersionId, _this.qrisVersionId) || other.qrisVersionId == _this.qrisVersionId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as Payment;
  return Object.hash(runtimeType,_this.id,_this.bookingId,_this.proofPath,_this.proofHash,_this.confirmedAmount,_this.senderBank,_this.senderAccountName,_this.status,_this.rejectReason,_this.adminId,_this.uploadedAt,_this.verifiedAt,_this.disputeId,_this.qrisVersionId);
}

@override
String toString() {
  final _this = this as Payment;
  return 'Payment(id: ${_this.id}, bookingId: ${_this.bookingId}, proofPath: ${_this.proofPath}, proofHash: ${_this.proofHash}, confirmedAmount: ${_this.confirmedAmount}, senderBank: ${_this.senderBank}, senderAccountName: ${_this.senderAccountName}, status: ${_this.status}, rejectReason: ${_this.rejectReason}, adminId: ${_this.adminId}, uploadedAt: ${_this.uploadedAt}, verifiedAt: ${_this.verifiedAt}, disputeId: ${_this.disputeId}, qrisVersionId: ${_this.qrisVersionId})';
}


}

/// @nodoc
abstract mixin class $PaymentCopyWith<$Res>  {
  factory $PaymentCopyWith(Payment value, $Res Function(Payment) _then) = _$PaymentCopyWithImpl;
@useResult
$Res call({
 String id, String bookingId, String proofPath, String proofHash, int? confirmedAmount, String senderBank, String senderAccountName, PaymentStatus status, String? rejectReason, String? adminId, DateTime uploadedAt, DateTime? verifiedAt, String? disputeId, String? qrisVersionId
});




}
/// @nodoc
class _$PaymentCopyWithImpl<$Res>
    implements $PaymentCopyWith<$Res> {
  _$PaymentCopyWithImpl(this._self, this._then);

  final Payment _self;
  final $Res Function(Payment) _then;

/// Create a copy of Payment
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? bookingId = null,Object? proofPath = null,Object? proofHash = null,Object? confirmedAmount = freezed,Object? senderBank = null,Object? senderAccountName = null,Object? status = null,Object? rejectReason = freezed,Object? adminId = freezed,Object? uploadedAt = null,Object? verifiedAt = freezed,Object? disputeId = freezed,Object? qrisVersionId = freezed,}) {
  return _then(Payment(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,bookingId: null == bookingId ? _self.bookingId : bookingId // ignore: cast_nullable_to_non_nullable
as String,proofPath: null == proofPath ? _self.proofPath : proofPath // ignore: cast_nullable_to_non_nullable
as String,proofHash: null == proofHash ? _self.proofHash : proofHash // ignore: cast_nullable_to_non_nullable
as String,confirmedAmount: freezed == confirmedAmount ? _self.confirmedAmount : confirmedAmount // ignore: cast_nullable_to_non_nullable
as int?,senderBank: null == senderBank ? _self.senderBank : senderBank // ignore: cast_nullable_to_non_nullable
as String,senderAccountName: null == senderAccountName ? _self.senderAccountName : senderAccountName // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as PaymentStatus,rejectReason: freezed == rejectReason ? _self.rejectReason : rejectReason // ignore: cast_nullable_to_non_nullable
as String?,adminId: freezed == adminId ? _self.adminId : adminId // ignore: cast_nullable_to_non_nullable
as String?,uploadedAt: null == uploadedAt ? _self.uploadedAt : uploadedAt // ignore: cast_nullable_to_non_nullable
as DateTime,verifiedAt: freezed == verifiedAt ? _self.verifiedAt : verifiedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,disputeId: freezed == disputeId ? _self.disputeId : disputeId // ignore: cast_nullable_to_non_nullable
as String?,qrisVersionId: freezed == qrisVersionId ? _self.qrisVersionId : qrisVersionId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [Payment].
extension PaymentPatterns on Payment {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Payment value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Payment() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Payment value)  $default,){
final _that = this;
switch (_that) {
case _Payment():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Payment value)?  $default,){
final _that = this;
switch (_that) {
case _Payment() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String bookingId,  String proofPath,  String proofHash,  int? confirmedAmount,  String senderBank,  String senderAccountName,  PaymentStatus status,  String? rejectReason,  String? adminId,  DateTime uploadedAt,  DateTime? verifiedAt,  String? disputeId,  String? qrisVersionId)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Payment() when $default != null:
return $default(_that.id,_that.bookingId,_that.proofPath,_that.proofHash,_that.confirmedAmount,_that.senderBank,_that.senderAccountName,_that.status,_that.rejectReason,_that.adminId,_that.uploadedAt,_that.verifiedAt,_that.disputeId,_that.qrisVersionId);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String bookingId,  String proofPath,  String proofHash,  int? confirmedAmount,  String senderBank,  String senderAccountName,  PaymentStatus status,  String? rejectReason,  String? adminId,  DateTime uploadedAt,  DateTime? verifiedAt,  String? disputeId,  String? qrisVersionId)  $default,) {final _that = this;
switch (_that) {
case _Payment():
return $default(_that.id,_that.bookingId,_that.proofPath,_that.proofHash,_that.confirmedAmount,_that.senderBank,_that.senderAccountName,_that.status,_that.rejectReason,_that.adminId,_that.uploadedAt,_that.verifiedAt,_that.disputeId,_that.qrisVersionId);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String bookingId,  String proofPath,  String proofHash,  int? confirmedAmount,  String senderBank,  String senderAccountName,  PaymentStatus status,  String? rejectReason,  String? adminId,  DateTime uploadedAt,  DateTime? verifiedAt,  String? disputeId,  String? qrisVersionId)?  $default,) {final _that = this;
switch (_that) {
case _Payment() when $default != null:
return $default(_that.id,_that.bookingId,_that.proofPath,_that.proofHash,_that.confirmedAmount,_that.senderBank,_that.senderAccountName,_that.status,_that.rejectReason,_that.adminId,_that.uploadedAt,_that.verifiedAt,_that.disputeId,_that.qrisVersionId);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Payment implements Payment {
  const _Payment({required this.id, required this.bookingId, required this.proofPath, required this.proofHash, this.confirmedAmount, required this.senderBank, required this.senderAccountName, this.status = PaymentStatus.pending, this.rejectReason, this.adminId, required this.uploadedAt, this.verifiedAt, this.disputeId, this.qrisVersionId});
  factory _Payment.fromJson(Map<String, dynamic> json) => _$PaymentFromJson(json);

@override final  String id;
@override final  String bookingId;
@override final  String proofPath;
@override final  String proofHash;
/// Nominal yang ditetapkan admin saat verifikasi (null sampai diverifikasi).
@override final  int? confirmedAmount;
@override final  String senderBank;
@override final  String senderAccountName;
@override@JsonKey() final  PaymentStatus status;
@override final  String? rejectReason;
@override final  String? adminId;
@override final  DateTime uploadedAt;
@override final  DateTime? verifiedAt;
/// Terisi bila pembayaran ini untuk ganti rugi sengketa (bukan booking).
@override final  String? disputeId;
/// Versi QRIS yang dipakai transaksi ini saat bukti diunggah.
@override final  String? qrisVersionId;

/// Create a copy of Payment
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PaymentCopyWith<_Payment> get copyWith => __$PaymentCopyWithImpl<_Payment>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PaymentToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Payment&&(identical(other.id, id) || other.id == id)&&(identical(other.bookingId, bookingId) || other.bookingId == bookingId)&&(identical(other.proofPath, proofPath) || other.proofPath == proofPath)&&(identical(other.proofHash, proofHash) || other.proofHash == proofHash)&&(identical(other.confirmedAmount, confirmedAmount) || other.confirmedAmount == confirmedAmount)&&(identical(other.senderBank, senderBank) || other.senderBank == senderBank)&&(identical(other.senderAccountName, senderAccountName) || other.senderAccountName == senderAccountName)&&(identical(other.status, status) || other.status == status)&&(identical(other.rejectReason, rejectReason) || other.rejectReason == rejectReason)&&(identical(other.adminId, adminId) || other.adminId == adminId)&&(identical(other.uploadedAt, uploadedAt) || other.uploadedAt == uploadedAt)&&(identical(other.verifiedAt, verifiedAt) || other.verifiedAt == verifiedAt)&&(identical(other.disputeId, disputeId) || other.disputeId == disputeId)&&(identical(other.qrisVersionId, qrisVersionId) || other.qrisVersionId == qrisVersionId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,bookingId,proofPath,proofHash,confirmedAmount,senderBank,senderAccountName,status,rejectReason,adminId,uploadedAt,verifiedAt,disputeId,qrisVersionId);
}

@override
String toString() {
    return 'Payment(id: $id, bookingId: $bookingId, proofPath: $proofPath, proofHash: $proofHash, confirmedAmount: $confirmedAmount, senderBank: $senderBank, senderAccountName: $senderAccountName, status: $status, rejectReason: $rejectReason, adminId: $adminId, uploadedAt: $uploadedAt, verifiedAt: $verifiedAt, disputeId: $disputeId, qrisVersionId: $qrisVersionId)';
}


}

/// @nodoc
abstract mixin class _$PaymentCopyWith<$Res> implements $PaymentCopyWith<$Res> {
  factory _$PaymentCopyWith(_Payment value, $Res Function(_Payment) _then) = __$PaymentCopyWithImpl;
@override @useResult
$Res call({
 String id, String bookingId, String proofPath, String proofHash, int? confirmedAmount, String senderBank, String senderAccountName, PaymentStatus status, String? rejectReason, String? adminId, DateTime uploadedAt, DateTime? verifiedAt, String? disputeId, String? qrisVersionId
});




}
/// @nodoc
class __$PaymentCopyWithImpl<$Res>
    implements _$PaymentCopyWith<$Res> {
  __$PaymentCopyWithImpl(this._self, this._then);

  final _Payment _self;
  final $Res Function(_Payment) _then;

/// Create a copy of Payment
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? bookingId = null,Object? proofPath = null,Object? proofHash = null,Object? confirmedAmount = freezed,Object? senderBank = null,Object? senderAccountName = null,Object? status = null,Object? rejectReason = freezed,Object? adminId = freezed,Object? uploadedAt = null,Object? verifiedAt = freezed,Object? disputeId = freezed,Object? qrisVersionId = freezed,}) {
  return _then(_Payment(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,bookingId: null == bookingId ? _self.bookingId : bookingId // ignore: cast_nullable_to_non_nullable
as String,proofPath: null == proofPath ? _self.proofPath : proofPath // ignore: cast_nullable_to_non_nullable
as String,proofHash: null == proofHash ? _self.proofHash : proofHash // ignore: cast_nullable_to_non_nullable
as String,confirmedAmount: freezed == confirmedAmount ? _self.confirmedAmount : confirmedAmount // ignore: cast_nullable_to_non_nullable
as int?,senderBank: null == senderBank ? _self.senderBank : senderBank // ignore: cast_nullable_to_non_nullable
as String,senderAccountName: null == senderAccountName ? _self.senderAccountName : senderAccountName // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as PaymentStatus,rejectReason: freezed == rejectReason ? _self.rejectReason : rejectReason // ignore: cast_nullable_to_non_nullable
as String?,adminId: freezed == adminId ? _self.adminId : adminId // ignore: cast_nullable_to_non_nullable
as String?,uploadedAt: null == uploadedAt ? _self.uploadedAt : uploadedAt // ignore: cast_nullable_to_non_nullable
as DateTime,verifiedAt: freezed == verifiedAt ? _self.verifiedAt : verifiedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,disputeId: freezed == disputeId ? _self.disputeId : disputeId // ignore: cast_nullable_to_non_nullable
as String?,qrisVersionId: freezed == qrisVersionId ? _self.qrisVersionId : qrisVersionId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$Cancellation {

 String get id; String get bookingId; CancelledBy get cancelledBy; int get refundAmount; DateTime get requestedAt; String? get reason; RefundStatus get status; String? get refundBank; String? get refundAccountNumber; String? get refundAccountName; String? get sentFromBank; String? get sentFromAccountName; String? get transferReference; String? get proofPath; String? get adminId; DateTime? get completedAt; bool get forceMajeure;
/// Create a copy of Cancellation
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CancellationCopyWith<Cancellation> get copyWith => _$CancellationCopyWithImpl<Cancellation>(this as Cancellation, _$identity);

  /// Serializes this Cancellation to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as Cancellation;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Cancellation&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.bookingId, _this.bookingId) || other.bookingId == _this.bookingId)&&(identical(other.cancelledBy, _this.cancelledBy) || other.cancelledBy == _this.cancelledBy)&&(identical(other.refundAmount, _this.refundAmount) || other.refundAmount == _this.refundAmount)&&(identical(other.requestedAt, _this.requestedAt) || other.requestedAt == _this.requestedAt)&&(identical(other.reason, _this.reason) || other.reason == _this.reason)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.refundBank, _this.refundBank) || other.refundBank == _this.refundBank)&&(identical(other.refundAccountNumber, _this.refundAccountNumber) || other.refundAccountNumber == _this.refundAccountNumber)&&(identical(other.refundAccountName, _this.refundAccountName) || other.refundAccountName == _this.refundAccountName)&&(identical(other.sentFromBank, _this.sentFromBank) || other.sentFromBank == _this.sentFromBank)&&(identical(other.sentFromAccountName, _this.sentFromAccountName) || other.sentFromAccountName == _this.sentFromAccountName)&&(identical(other.transferReference, _this.transferReference) || other.transferReference == _this.transferReference)&&(identical(other.proofPath, _this.proofPath) || other.proofPath == _this.proofPath)&&(identical(other.adminId, _this.adminId) || other.adminId == _this.adminId)&&(identical(other.completedAt, _this.completedAt) || other.completedAt == _this.completedAt)&&(identical(other.forceMajeure, _this.forceMajeure) || other.forceMajeure == _this.forceMajeure));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as Cancellation;
  return Object.hash(runtimeType,_this.id,_this.bookingId,_this.cancelledBy,_this.refundAmount,_this.requestedAt,_this.reason,_this.status,_this.refundBank,_this.refundAccountNumber,_this.refundAccountName,_this.sentFromBank,_this.sentFromAccountName,_this.transferReference,_this.proofPath,_this.adminId,_this.completedAt,_this.forceMajeure);
}

@override
String toString() {
  final _this = this as Cancellation;
  return 'Cancellation(id: ${_this.id}, bookingId: ${_this.bookingId}, cancelledBy: ${_this.cancelledBy}, refundAmount: ${_this.refundAmount}, requestedAt: ${_this.requestedAt}, reason: ${_this.reason}, status: ${_this.status}, refundBank: ${_this.refundBank}, refundAccountNumber: ${_this.refundAccountNumber}, refundAccountName: ${_this.refundAccountName}, sentFromBank: ${_this.sentFromBank}, sentFromAccountName: ${_this.sentFromAccountName}, transferReference: ${_this.transferReference}, proofPath: ${_this.proofPath}, adminId: ${_this.adminId}, completedAt: ${_this.completedAt}, forceMajeure: ${_this.forceMajeure})';
}


}

/// @nodoc
abstract mixin class $CancellationCopyWith<$Res>  {
  factory $CancellationCopyWith(Cancellation value, $Res Function(Cancellation) _then) = _$CancellationCopyWithImpl;
@useResult
$Res call({
 String id, String bookingId, CancelledBy cancelledBy, int refundAmount, DateTime requestedAt, String? reason, RefundStatus status, String? refundBank, String? refundAccountNumber, String? refundAccountName, String? sentFromBank, String? sentFromAccountName, String? transferReference, String? proofPath, String? adminId, DateTime? completedAt, bool forceMajeure
});




}
/// @nodoc
class _$CancellationCopyWithImpl<$Res>
    implements $CancellationCopyWith<$Res> {
  _$CancellationCopyWithImpl(this._self, this._then);

  final Cancellation _self;
  final $Res Function(Cancellation) _then;

/// Create a copy of Cancellation
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? bookingId = null,Object? cancelledBy = null,Object? refundAmount = null,Object? requestedAt = null,Object? reason = freezed,Object? status = null,Object? refundBank = freezed,Object? refundAccountNumber = freezed,Object? refundAccountName = freezed,Object? sentFromBank = freezed,Object? sentFromAccountName = freezed,Object? transferReference = freezed,Object? proofPath = freezed,Object? adminId = freezed,Object? completedAt = freezed,Object? forceMajeure = null,}) {
  return _then(Cancellation(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,bookingId: null == bookingId ? _self.bookingId : bookingId // ignore: cast_nullable_to_non_nullable
as String,cancelledBy: null == cancelledBy ? _self.cancelledBy : cancelledBy // ignore: cast_nullable_to_non_nullable
as CancelledBy,refundAmount: null == refundAmount ? _self.refundAmount : refundAmount // ignore: cast_nullable_to_non_nullable
as int,requestedAt: null == requestedAt ? _self.requestedAt : requestedAt // ignore: cast_nullable_to_non_nullable
as DateTime,reason: freezed == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as String?,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as RefundStatus,refundBank: freezed == refundBank ? _self.refundBank : refundBank // ignore: cast_nullable_to_non_nullable
as String?,refundAccountNumber: freezed == refundAccountNumber ? _self.refundAccountNumber : refundAccountNumber // ignore: cast_nullable_to_non_nullable
as String?,refundAccountName: freezed == refundAccountName ? _self.refundAccountName : refundAccountName // ignore: cast_nullable_to_non_nullable
as String?,sentFromBank: freezed == sentFromBank ? _self.sentFromBank : sentFromBank // ignore: cast_nullable_to_non_nullable
as String?,sentFromAccountName: freezed == sentFromAccountName ? _self.sentFromAccountName : sentFromAccountName // ignore: cast_nullable_to_non_nullable
as String?,transferReference: freezed == transferReference ? _self.transferReference : transferReference // ignore: cast_nullable_to_non_nullable
as String?,proofPath: freezed == proofPath ? _self.proofPath : proofPath // ignore: cast_nullable_to_non_nullable
as String?,adminId: freezed == adminId ? _self.adminId : adminId // ignore: cast_nullable_to_non_nullable
as String?,completedAt: freezed == completedAt ? _self.completedAt : completedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,forceMajeure: null == forceMajeure ? _self.forceMajeure : forceMajeure // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [Cancellation].
extension CancellationPatterns on Cancellation {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Cancellation value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Cancellation() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Cancellation value)  $default,){
final _that = this;
switch (_that) {
case _Cancellation():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Cancellation value)?  $default,){
final _that = this;
switch (_that) {
case _Cancellation() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String bookingId,  CancelledBy cancelledBy,  int refundAmount,  DateTime requestedAt,  String? reason,  RefundStatus status,  String? refundBank,  String? refundAccountNumber,  String? refundAccountName,  String? sentFromBank,  String? sentFromAccountName,  String? transferReference,  String? proofPath,  String? adminId,  DateTime? completedAt,  bool forceMajeure)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Cancellation() when $default != null:
return $default(_that.id,_that.bookingId,_that.cancelledBy,_that.refundAmount,_that.requestedAt,_that.reason,_that.status,_that.refundBank,_that.refundAccountNumber,_that.refundAccountName,_that.sentFromBank,_that.sentFromAccountName,_that.transferReference,_that.proofPath,_that.adminId,_that.completedAt,_that.forceMajeure);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String bookingId,  CancelledBy cancelledBy,  int refundAmount,  DateTime requestedAt,  String? reason,  RefundStatus status,  String? refundBank,  String? refundAccountNumber,  String? refundAccountName,  String? sentFromBank,  String? sentFromAccountName,  String? transferReference,  String? proofPath,  String? adminId,  DateTime? completedAt,  bool forceMajeure)  $default,) {final _that = this;
switch (_that) {
case _Cancellation():
return $default(_that.id,_that.bookingId,_that.cancelledBy,_that.refundAmount,_that.requestedAt,_that.reason,_that.status,_that.refundBank,_that.refundAccountNumber,_that.refundAccountName,_that.sentFromBank,_that.sentFromAccountName,_that.transferReference,_that.proofPath,_that.adminId,_that.completedAt,_that.forceMajeure);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String bookingId,  CancelledBy cancelledBy,  int refundAmount,  DateTime requestedAt,  String? reason,  RefundStatus status,  String? refundBank,  String? refundAccountNumber,  String? refundAccountName,  String? sentFromBank,  String? sentFromAccountName,  String? transferReference,  String? proofPath,  String? adminId,  DateTime? completedAt,  bool forceMajeure)?  $default,) {final _that = this;
switch (_that) {
case _Cancellation() when $default != null:
return $default(_that.id,_that.bookingId,_that.cancelledBy,_that.refundAmount,_that.requestedAt,_that.reason,_that.status,_that.refundBank,_that.refundAccountNumber,_that.refundAccountName,_that.sentFromBank,_that.sentFromAccountName,_that.transferReference,_that.proofPath,_that.adminId,_that.completedAt,_that.forceMajeure);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Cancellation extends Cancellation {
  const _Cancellation({required this.id, required this.bookingId, required this.cancelledBy, required this.refundAmount, required this.requestedAt, this.reason, this.status = RefundStatus.processing, this.refundBank, this.refundAccountNumber, this.refundAccountName, this.sentFromBank, this.sentFromAccountName, this.transferReference, this.proofPath, this.adminId, this.completedAt, this.forceMajeure = false}): super._();
  factory _Cancellation.fromJson(Map<String, dynamic> json) => _$CancellationFromJson(json);

@override final  String id;
@override final  String bookingId;
@override final  CancelledBy cancelledBy;
@override final  int refundAmount;
@override final  DateTime requestedAt;
@override final  String? reason;
@override@JsonKey() final  RefundStatus status;
@override final  String? refundBank;
@override final  String? refundAccountNumber;
@override final  String? refundAccountName;
@override final  String? sentFromBank;
@override final  String? sentFromAccountName;
@override final  String? transferReference;
@override final  String? proofPath;
@override final  String? adminId;
@override final  DateTime? completedAt;
@override@JsonKey() final  bool forceMajeure;

/// Create a copy of Cancellation
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CancellationCopyWith<_Cancellation> get copyWith => __$CancellationCopyWithImpl<_Cancellation>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CancellationToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Cancellation&&(identical(other.id, id) || other.id == id)&&(identical(other.bookingId, bookingId) || other.bookingId == bookingId)&&(identical(other.cancelledBy, cancelledBy) || other.cancelledBy == cancelledBy)&&(identical(other.refundAmount, refundAmount) || other.refundAmount == refundAmount)&&(identical(other.requestedAt, requestedAt) || other.requestedAt == requestedAt)&&(identical(other.reason, reason) || other.reason == reason)&&(identical(other.status, status) || other.status == status)&&(identical(other.refundBank, refundBank) || other.refundBank == refundBank)&&(identical(other.refundAccountNumber, refundAccountNumber) || other.refundAccountNumber == refundAccountNumber)&&(identical(other.refundAccountName, refundAccountName) || other.refundAccountName == refundAccountName)&&(identical(other.sentFromBank, sentFromBank) || other.sentFromBank == sentFromBank)&&(identical(other.sentFromAccountName, sentFromAccountName) || other.sentFromAccountName == sentFromAccountName)&&(identical(other.transferReference, transferReference) || other.transferReference == transferReference)&&(identical(other.proofPath, proofPath) || other.proofPath == proofPath)&&(identical(other.adminId, adminId) || other.adminId == adminId)&&(identical(other.completedAt, completedAt) || other.completedAt == completedAt)&&(identical(other.forceMajeure, forceMajeure) || other.forceMajeure == forceMajeure));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,bookingId,cancelledBy,refundAmount,requestedAt,reason,status,refundBank,refundAccountNumber,refundAccountName,sentFromBank,sentFromAccountName,transferReference,proofPath,adminId,completedAt,forceMajeure);
}

@override
String toString() {
    return 'Cancellation(id: $id, bookingId: $bookingId, cancelledBy: $cancelledBy, refundAmount: $refundAmount, requestedAt: $requestedAt, reason: $reason, status: $status, refundBank: $refundBank, refundAccountNumber: $refundAccountNumber, refundAccountName: $refundAccountName, sentFromBank: $sentFromBank, sentFromAccountName: $sentFromAccountName, transferReference: $transferReference, proofPath: $proofPath, adminId: $adminId, completedAt: $completedAt, forceMajeure: $forceMajeure)';
}


}

/// @nodoc
abstract mixin class _$CancellationCopyWith<$Res> implements $CancellationCopyWith<$Res> {
  factory _$CancellationCopyWith(_Cancellation value, $Res Function(_Cancellation) _then) = __$CancellationCopyWithImpl;
@override @useResult
$Res call({
 String id, String bookingId, CancelledBy cancelledBy, int refundAmount, DateTime requestedAt, String? reason, RefundStatus status, String? refundBank, String? refundAccountNumber, String? refundAccountName, String? sentFromBank, String? sentFromAccountName, String? transferReference, String? proofPath, String? adminId, DateTime? completedAt, bool forceMajeure
});




}
/// @nodoc
class __$CancellationCopyWithImpl<$Res>
    implements _$CancellationCopyWith<$Res> {
  __$CancellationCopyWithImpl(this._self, this._then);

  final _Cancellation _self;
  final $Res Function(_Cancellation) _then;

/// Create a copy of Cancellation
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? bookingId = null,Object? cancelledBy = null,Object? refundAmount = null,Object? requestedAt = null,Object? reason = freezed,Object? status = null,Object? refundBank = freezed,Object? refundAccountNumber = freezed,Object? refundAccountName = freezed,Object? sentFromBank = freezed,Object? sentFromAccountName = freezed,Object? transferReference = freezed,Object? proofPath = freezed,Object? adminId = freezed,Object? completedAt = freezed,Object? forceMajeure = null,}) {
  return _then(_Cancellation(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,bookingId: null == bookingId ? _self.bookingId : bookingId // ignore: cast_nullable_to_non_nullable
as String,cancelledBy: null == cancelledBy ? _self.cancelledBy : cancelledBy // ignore: cast_nullable_to_non_nullable
as CancelledBy,refundAmount: null == refundAmount ? _self.refundAmount : refundAmount // ignore: cast_nullable_to_non_nullable
as int,requestedAt: null == requestedAt ? _self.requestedAt : requestedAt // ignore: cast_nullable_to_non_nullable
as DateTime,reason: freezed == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as String?,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as RefundStatus,refundBank: freezed == refundBank ? _self.refundBank : refundBank // ignore: cast_nullable_to_non_nullable
as String?,refundAccountNumber: freezed == refundAccountNumber ? _self.refundAccountNumber : refundAccountNumber // ignore: cast_nullable_to_non_nullable
as String?,refundAccountName: freezed == refundAccountName ? _self.refundAccountName : refundAccountName // ignore: cast_nullable_to_non_nullable
as String?,sentFromBank: freezed == sentFromBank ? _self.sentFromBank : sentFromBank // ignore: cast_nullable_to_non_nullable
as String?,sentFromAccountName: freezed == sentFromAccountName ? _self.sentFromAccountName : sentFromAccountName // ignore: cast_nullable_to_non_nullable
as String?,transferReference: freezed == transferReference ? _self.transferReference : transferReference // ignore: cast_nullable_to_non_nullable
as String?,proofPath: freezed == proofPath ? _self.proofPath : proofPath // ignore: cast_nullable_to_non_nullable
as String?,adminId: freezed == adminId ? _self.adminId : adminId // ignore: cast_nullable_to_non_nullable
as String?,completedAt: freezed == completedAt ? _self.completedAt : completedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,forceMajeure: null == forceMajeure ? _self.forceMajeure : forceMajeure // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}


/// @nodoc
mixin _$Payout {

 String get id; String get bookingId; String get partnerId; int get gross; int get partnerFee; int get net; DateTime get readyAt; String get recipientBank; String get recipientAccountNumber; String get recipientAccountName; PayoutStatus get status; String? get sentFromBank; String? get sentFromAccountName; String? get transferReference; String? get proofPath; String? get adminId; DateTime? get paidAt; bool get heldByDispute;
/// Create a copy of Payout
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PayoutCopyWith<Payout> get copyWith => _$PayoutCopyWithImpl<Payout>(this as Payout, _$identity);

  /// Serializes this Payout to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as Payout;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Payout&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.bookingId, _this.bookingId) || other.bookingId == _this.bookingId)&&(identical(other.partnerId, _this.partnerId) || other.partnerId == _this.partnerId)&&(identical(other.gross, _this.gross) || other.gross == _this.gross)&&(identical(other.partnerFee, _this.partnerFee) || other.partnerFee == _this.partnerFee)&&(identical(other.net, _this.net) || other.net == _this.net)&&(identical(other.readyAt, _this.readyAt) || other.readyAt == _this.readyAt)&&(identical(other.recipientBank, _this.recipientBank) || other.recipientBank == _this.recipientBank)&&(identical(other.recipientAccountNumber, _this.recipientAccountNumber) || other.recipientAccountNumber == _this.recipientAccountNumber)&&(identical(other.recipientAccountName, _this.recipientAccountName) || other.recipientAccountName == _this.recipientAccountName)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.sentFromBank, _this.sentFromBank) || other.sentFromBank == _this.sentFromBank)&&(identical(other.sentFromAccountName, _this.sentFromAccountName) || other.sentFromAccountName == _this.sentFromAccountName)&&(identical(other.transferReference, _this.transferReference) || other.transferReference == _this.transferReference)&&(identical(other.proofPath, _this.proofPath) || other.proofPath == _this.proofPath)&&(identical(other.adminId, _this.adminId) || other.adminId == _this.adminId)&&(identical(other.paidAt, _this.paidAt) || other.paidAt == _this.paidAt)&&(identical(other.heldByDispute, _this.heldByDispute) || other.heldByDispute == _this.heldByDispute));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as Payout;
  return Object.hash(runtimeType,_this.id,_this.bookingId,_this.partnerId,_this.gross,_this.partnerFee,_this.net,_this.readyAt,_this.recipientBank,_this.recipientAccountNumber,_this.recipientAccountName,_this.status,_this.sentFromBank,_this.sentFromAccountName,_this.transferReference,_this.proofPath,_this.adminId,_this.paidAt,_this.heldByDispute);
}

@override
String toString() {
  final _this = this as Payout;
  return 'Payout(id: ${_this.id}, bookingId: ${_this.bookingId}, partnerId: ${_this.partnerId}, gross: ${_this.gross}, partnerFee: ${_this.partnerFee}, net: ${_this.net}, readyAt: ${_this.readyAt}, recipientBank: ${_this.recipientBank}, recipientAccountNumber: ${_this.recipientAccountNumber}, recipientAccountName: ${_this.recipientAccountName}, status: ${_this.status}, sentFromBank: ${_this.sentFromBank}, sentFromAccountName: ${_this.sentFromAccountName}, transferReference: ${_this.transferReference}, proofPath: ${_this.proofPath}, adminId: ${_this.adminId}, paidAt: ${_this.paidAt}, heldByDispute: ${_this.heldByDispute})';
}


}

/// @nodoc
abstract mixin class $PayoutCopyWith<$Res>  {
  factory $PayoutCopyWith(Payout value, $Res Function(Payout) _then) = _$PayoutCopyWithImpl;
@useResult
$Res call({
 String id, String bookingId, String partnerId, int gross, int partnerFee, int net, DateTime readyAt, String recipientBank, String recipientAccountNumber, String recipientAccountName, PayoutStatus status, String? sentFromBank, String? sentFromAccountName, String? transferReference, String? proofPath, String? adminId, DateTime? paidAt, bool heldByDispute
});




}
/// @nodoc
class _$PayoutCopyWithImpl<$Res>
    implements $PayoutCopyWith<$Res> {
  _$PayoutCopyWithImpl(this._self, this._then);

  final Payout _self;
  final $Res Function(Payout) _then;

/// Create a copy of Payout
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? bookingId = null,Object? partnerId = null,Object? gross = null,Object? partnerFee = null,Object? net = null,Object? readyAt = null,Object? recipientBank = null,Object? recipientAccountNumber = null,Object? recipientAccountName = null,Object? status = null,Object? sentFromBank = freezed,Object? sentFromAccountName = freezed,Object? transferReference = freezed,Object? proofPath = freezed,Object? adminId = freezed,Object? paidAt = freezed,Object? heldByDispute = null,}) {
  return _then(Payout(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,bookingId: null == bookingId ? _self.bookingId : bookingId // ignore: cast_nullable_to_non_nullable
as String,partnerId: null == partnerId ? _self.partnerId : partnerId // ignore: cast_nullable_to_non_nullable
as String,gross: null == gross ? _self.gross : gross // ignore: cast_nullable_to_non_nullable
as int,partnerFee: null == partnerFee ? _self.partnerFee : partnerFee // ignore: cast_nullable_to_non_nullable
as int,net: null == net ? _self.net : net // ignore: cast_nullable_to_non_nullable
as int,readyAt: null == readyAt ? _self.readyAt : readyAt // ignore: cast_nullable_to_non_nullable
as DateTime,recipientBank: null == recipientBank ? _self.recipientBank : recipientBank // ignore: cast_nullable_to_non_nullable
as String,recipientAccountNumber: null == recipientAccountNumber ? _self.recipientAccountNumber : recipientAccountNumber // ignore: cast_nullable_to_non_nullable
as String,recipientAccountName: null == recipientAccountName ? _self.recipientAccountName : recipientAccountName // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as PayoutStatus,sentFromBank: freezed == sentFromBank ? _self.sentFromBank : sentFromBank // ignore: cast_nullable_to_non_nullable
as String?,sentFromAccountName: freezed == sentFromAccountName ? _self.sentFromAccountName : sentFromAccountName // ignore: cast_nullable_to_non_nullable
as String?,transferReference: freezed == transferReference ? _self.transferReference : transferReference // ignore: cast_nullable_to_non_nullable
as String?,proofPath: freezed == proofPath ? _self.proofPath : proofPath // ignore: cast_nullable_to_non_nullable
as String?,adminId: freezed == adminId ? _self.adminId : adminId // ignore: cast_nullable_to_non_nullable
as String?,paidAt: freezed == paidAt ? _self.paidAt : paidAt // ignore: cast_nullable_to_non_nullable
as DateTime?,heldByDispute: null == heldByDispute ? _self.heldByDispute : heldByDispute // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [Payout].
extension PayoutPatterns on Payout {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Payout value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Payout() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Payout value)  $default,){
final _that = this;
switch (_that) {
case _Payout():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Payout value)?  $default,){
final _that = this;
switch (_that) {
case _Payout() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String bookingId,  String partnerId,  int gross,  int partnerFee,  int net,  DateTime readyAt,  String recipientBank,  String recipientAccountNumber,  String recipientAccountName,  PayoutStatus status,  String? sentFromBank,  String? sentFromAccountName,  String? transferReference,  String? proofPath,  String? adminId,  DateTime? paidAt,  bool heldByDispute)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Payout() when $default != null:
return $default(_that.id,_that.bookingId,_that.partnerId,_that.gross,_that.partnerFee,_that.net,_that.readyAt,_that.recipientBank,_that.recipientAccountNumber,_that.recipientAccountName,_that.status,_that.sentFromBank,_that.sentFromAccountName,_that.transferReference,_that.proofPath,_that.adminId,_that.paidAt,_that.heldByDispute);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String bookingId,  String partnerId,  int gross,  int partnerFee,  int net,  DateTime readyAt,  String recipientBank,  String recipientAccountNumber,  String recipientAccountName,  PayoutStatus status,  String? sentFromBank,  String? sentFromAccountName,  String? transferReference,  String? proofPath,  String? adminId,  DateTime? paidAt,  bool heldByDispute)  $default,) {final _that = this;
switch (_that) {
case _Payout():
return $default(_that.id,_that.bookingId,_that.partnerId,_that.gross,_that.partnerFee,_that.net,_that.readyAt,_that.recipientBank,_that.recipientAccountNumber,_that.recipientAccountName,_that.status,_that.sentFromBank,_that.sentFromAccountName,_that.transferReference,_that.proofPath,_that.adminId,_that.paidAt,_that.heldByDispute);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String bookingId,  String partnerId,  int gross,  int partnerFee,  int net,  DateTime readyAt,  String recipientBank,  String recipientAccountNumber,  String recipientAccountName,  PayoutStatus status,  String? sentFromBank,  String? sentFromAccountName,  String? transferReference,  String? proofPath,  String? adminId,  DateTime? paidAt,  bool heldByDispute)?  $default,) {final _that = this;
switch (_that) {
case _Payout() when $default != null:
return $default(_that.id,_that.bookingId,_that.partnerId,_that.gross,_that.partnerFee,_that.net,_that.readyAt,_that.recipientBank,_that.recipientAccountNumber,_that.recipientAccountName,_that.status,_that.sentFromBank,_that.sentFromAccountName,_that.transferReference,_that.proofPath,_that.adminId,_that.paidAt,_that.heldByDispute);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Payout extends Payout {
  const _Payout({required this.id, required this.bookingId, required this.partnerId, required this.gross, required this.partnerFee, required this.net, required this.readyAt, required this.recipientBank, required this.recipientAccountNumber, required this.recipientAccountName, this.status = PayoutStatus.held, this.sentFromBank, this.sentFromAccountName, this.transferReference, this.proofPath, this.adminId, this.paidAt, this.heldByDispute = false}): super._();
  factory _Payout.fromJson(Map<String, dynamic> json) => _$PayoutFromJson(json);

@override final  String id;
@override final  String bookingId;
@override final  String partnerId;
@override final  int gross;
@override final  int partnerFee;
@override final  int net;
@override final  DateTime readyAt;
@override final  String recipientBank;
@override final  String recipientAccountNumber;
@override final  String recipientAccountName;
@override@JsonKey() final  PayoutStatus status;
@override final  String? sentFromBank;
@override final  String? sentFromAccountName;
@override final  String? transferReference;
@override final  String? proofPath;
@override final  String? adminId;
@override final  DateTime? paidAt;
@override@JsonKey() final  bool heldByDispute;

/// Create a copy of Payout
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PayoutCopyWith<_Payout> get copyWith => __$PayoutCopyWithImpl<_Payout>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PayoutToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Payout&&(identical(other.id, id) || other.id == id)&&(identical(other.bookingId, bookingId) || other.bookingId == bookingId)&&(identical(other.partnerId, partnerId) || other.partnerId == partnerId)&&(identical(other.gross, gross) || other.gross == gross)&&(identical(other.partnerFee, partnerFee) || other.partnerFee == partnerFee)&&(identical(other.net, net) || other.net == net)&&(identical(other.readyAt, readyAt) || other.readyAt == readyAt)&&(identical(other.recipientBank, recipientBank) || other.recipientBank == recipientBank)&&(identical(other.recipientAccountNumber, recipientAccountNumber) || other.recipientAccountNumber == recipientAccountNumber)&&(identical(other.recipientAccountName, recipientAccountName) || other.recipientAccountName == recipientAccountName)&&(identical(other.status, status) || other.status == status)&&(identical(other.sentFromBank, sentFromBank) || other.sentFromBank == sentFromBank)&&(identical(other.sentFromAccountName, sentFromAccountName) || other.sentFromAccountName == sentFromAccountName)&&(identical(other.transferReference, transferReference) || other.transferReference == transferReference)&&(identical(other.proofPath, proofPath) || other.proofPath == proofPath)&&(identical(other.adminId, adminId) || other.adminId == adminId)&&(identical(other.paidAt, paidAt) || other.paidAt == paidAt)&&(identical(other.heldByDispute, heldByDispute) || other.heldByDispute == heldByDispute));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,bookingId,partnerId,gross,partnerFee,net,readyAt,recipientBank,recipientAccountNumber,recipientAccountName,status,sentFromBank,sentFromAccountName,transferReference,proofPath,adminId,paidAt,heldByDispute);
}

@override
String toString() {
    return 'Payout(id: $id, bookingId: $bookingId, partnerId: $partnerId, gross: $gross, partnerFee: $partnerFee, net: $net, readyAt: $readyAt, recipientBank: $recipientBank, recipientAccountNumber: $recipientAccountNumber, recipientAccountName: $recipientAccountName, status: $status, sentFromBank: $sentFromBank, sentFromAccountName: $sentFromAccountName, transferReference: $transferReference, proofPath: $proofPath, adminId: $adminId, paidAt: $paidAt, heldByDispute: $heldByDispute)';
}


}

/// @nodoc
abstract mixin class _$PayoutCopyWith<$Res> implements $PayoutCopyWith<$Res> {
  factory _$PayoutCopyWith(_Payout value, $Res Function(_Payout) _then) = __$PayoutCopyWithImpl;
@override @useResult
$Res call({
 String id, String bookingId, String partnerId, int gross, int partnerFee, int net, DateTime readyAt, String recipientBank, String recipientAccountNumber, String recipientAccountName, PayoutStatus status, String? sentFromBank, String? sentFromAccountName, String? transferReference, String? proofPath, String? adminId, DateTime? paidAt, bool heldByDispute
});




}
/// @nodoc
class __$PayoutCopyWithImpl<$Res>
    implements _$PayoutCopyWith<$Res> {
  __$PayoutCopyWithImpl(this._self, this._then);

  final _Payout _self;
  final $Res Function(_Payout) _then;

/// Create a copy of Payout
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? bookingId = null,Object? partnerId = null,Object? gross = null,Object? partnerFee = null,Object? net = null,Object? readyAt = null,Object? recipientBank = null,Object? recipientAccountNumber = null,Object? recipientAccountName = null,Object? status = null,Object? sentFromBank = freezed,Object? sentFromAccountName = freezed,Object? transferReference = freezed,Object? proofPath = freezed,Object? adminId = freezed,Object? paidAt = freezed,Object? heldByDispute = null,}) {
  return _then(_Payout(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,bookingId: null == bookingId ? _self.bookingId : bookingId // ignore: cast_nullable_to_non_nullable
as String,partnerId: null == partnerId ? _self.partnerId : partnerId // ignore: cast_nullable_to_non_nullable
as String,gross: null == gross ? _self.gross : gross // ignore: cast_nullable_to_non_nullable
as int,partnerFee: null == partnerFee ? _self.partnerFee : partnerFee // ignore: cast_nullable_to_non_nullable
as int,net: null == net ? _self.net : net // ignore: cast_nullable_to_non_nullable
as int,readyAt: null == readyAt ? _self.readyAt : readyAt // ignore: cast_nullable_to_non_nullable
as DateTime,recipientBank: null == recipientBank ? _self.recipientBank : recipientBank // ignore: cast_nullable_to_non_nullable
as String,recipientAccountNumber: null == recipientAccountNumber ? _self.recipientAccountNumber : recipientAccountNumber // ignore: cast_nullable_to_non_nullable
as String,recipientAccountName: null == recipientAccountName ? _self.recipientAccountName : recipientAccountName // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as PayoutStatus,sentFromBank: freezed == sentFromBank ? _self.sentFromBank : sentFromBank // ignore: cast_nullable_to_non_nullable
as String?,sentFromAccountName: freezed == sentFromAccountName ? _self.sentFromAccountName : sentFromAccountName // ignore: cast_nullable_to_non_nullable
as String?,transferReference: freezed == transferReference ? _self.transferReference : transferReference // ignore: cast_nullable_to_non_nullable
as String?,proofPath: freezed == proofPath ? _self.proofPath : proofPath // ignore: cast_nullable_to_non_nullable
as String?,adminId: freezed == adminId ? _self.adminId : adminId // ignore: cast_nullable_to_non_nullable
as String?,paidAt: freezed == paidAt ? _self.paidAt : paidAt // ignore: cast_nullable_to_non_nullable
as DateTime?,heldByDispute: null == heldByDispute ? _self.heldByDispute : heldByDispute // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}


/// @nodoc
mixin _$Rating {

 String get id; String get bookingId; int get value; List<String> get labels; String? get comment;/// Nama penyewa disamarkan di daftar ulasan publik.
 bool get anonymous;/// Balasan mitra (satu per ulasan, boleh diubah/dikosongkan).
 String? get reply; DateTime? get repliedAt;/// Moderasi admin: disembunyikan dari daftar publik (tetap tersimpan).
 DateTime? get hiddenAt; String? get hiddenReason; DateTime get createdAt;
/// Create a copy of Rating
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RatingCopyWith<Rating> get copyWith => _$RatingCopyWithImpl<Rating>(this as Rating, _$identity);

  /// Serializes this Rating to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as Rating;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Rating&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.bookingId, _this.bookingId) || other.bookingId == _this.bookingId)&&(identical(other.value, _this.value) || other.value == _this.value)&&const DeepCollectionEquality().equals(other.labels, _this.labels)&&(identical(other.comment, _this.comment) || other.comment == _this.comment)&&(identical(other.anonymous, _this.anonymous) || other.anonymous == _this.anonymous)&&(identical(other.reply, _this.reply) || other.reply == _this.reply)&&(identical(other.repliedAt, _this.repliedAt) || other.repliedAt == _this.repliedAt)&&(identical(other.hiddenAt, _this.hiddenAt) || other.hiddenAt == _this.hiddenAt)&&(identical(other.hiddenReason, _this.hiddenReason) || other.hiddenReason == _this.hiddenReason)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as Rating;
  return Object.hash(runtimeType,_this.id,_this.bookingId,_this.value,const DeepCollectionEquality().hash(_this.labels),_this.comment,_this.anonymous,_this.reply,_this.repliedAt,_this.hiddenAt,_this.hiddenReason,_this.createdAt);
}

@override
String toString() {
  final _this = this as Rating;
  return 'Rating(id: ${_this.id}, bookingId: ${_this.bookingId}, value: ${_this.value}, labels: ${_this.labels}, comment: ${_this.comment}, anonymous: ${_this.anonymous}, reply: ${_this.reply}, repliedAt: ${_this.repliedAt}, hiddenAt: ${_this.hiddenAt}, hiddenReason: ${_this.hiddenReason}, createdAt: ${_this.createdAt})';
}


}

/// @nodoc
abstract mixin class $RatingCopyWith<$Res>  {
  factory $RatingCopyWith(Rating value, $Res Function(Rating) _then) = _$RatingCopyWithImpl;
@useResult
$Res call({
 String id, String bookingId, int value, List<String> labels, String? comment, bool anonymous, String? reply, DateTime? repliedAt, DateTime? hiddenAt, String? hiddenReason, DateTime createdAt
});




}
/// @nodoc
class _$RatingCopyWithImpl<$Res>
    implements $RatingCopyWith<$Res> {
  _$RatingCopyWithImpl(this._self, this._then);

  final Rating _self;
  final $Res Function(Rating) _then;

/// Create a copy of Rating
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? bookingId = null,Object? value = null,Object? labels = null,Object? comment = freezed,Object? anonymous = null,Object? reply = freezed,Object? repliedAt = freezed,Object? hiddenAt = freezed,Object? hiddenReason = freezed,Object? createdAt = null,}) {
  return _then(Rating(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,bookingId: null == bookingId ? _self.bookingId : bookingId // ignore: cast_nullable_to_non_nullable
as String,value: null == value ? _self.value : value // ignore: cast_nullable_to_non_nullable
as int,labels: null == labels ? _self.labels : labels // ignore: cast_nullable_to_non_nullable
as List<String>,comment: freezed == comment ? _self.comment : comment // ignore: cast_nullable_to_non_nullable
as String?,anonymous: null == anonymous ? _self.anonymous : anonymous // ignore: cast_nullable_to_non_nullable
as bool,reply: freezed == reply ? _self.reply : reply // ignore: cast_nullable_to_non_nullable
as String?,repliedAt: freezed == repliedAt ? _self.repliedAt : repliedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,hiddenAt: freezed == hiddenAt ? _self.hiddenAt : hiddenAt // ignore: cast_nullable_to_non_nullable
as DateTime?,hiddenReason: freezed == hiddenReason ? _self.hiddenReason : hiddenReason // ignore: cast_nullable_to_non_nullable
as String?,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [Rating].
extension RatingPatterns on Rating {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Rating value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Rating() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Rating value)  $default,){
final _that = this;
switch (_that) {
case _Rating():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Rating value)?  $default,){
final _that = this;
switch (_that) {
case _Rating() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String bookingId,  int value,  List<String> labels,  String? comment,  bool anonymous,  String? reply,  DateTime? repliedAt,  DateTime? hiddenAt,  String? hiddenReason,  DateTime createdAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Rating() when $default != null:
return $default(_that.id,_that.bookingId,_that.value,_that.labels,_that.comment,_that.anonymous,_that.reply,_that.repliedAt,_that.hiddenAt,_that.hiddenReason,_that.createdAt);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String bookingId,  int value,  List<String> labels,  String? comment,  bool anonymous,  String? reply,  DateTime? repliedAt,  DateTime? hiddenAt,  String? hiddenReason,  DateTime createdAt)  $default,) {final _that = this;
switch (_that) {
case _Rating():
return $default(_that.id,_that.bookingId,_that.value,_that.labels,_that.comment,_that.anonymous,_that.reply,_that.repliedAt,_that.hiddenAt,_that.hiddenReason,_that.createdAt);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String bookingId,  int value,  List<String> labels,  String? comment,  bool anonymous,  String? reply,  DateTime? repliedAt,  DateTime? hiddenAt,  String? hiddenReason,  DateTime createdAt)?  $default,) {final _that = this;
switch (_that) {
case _Rating() when $default != null:
return $default(_that.id,_that.bookingId,_that.value,_that.labels,_that.comment,_that.anonymous,_that.reply,_that.repliedAt,_that.hiddenAt,_that.hiddenReason,_that.createdAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Rating implements Rating {
  const _Rating({required this.id, required this.bookingId, required this.value,  List<String> labels = const [], this.comment, this.anonymous = false, this.reply, this.repliedAt, this.hiddenAt, this.hiddenReason, required this.createdAt}): _labels = labels;
  factory _Rating.fromJson(Map<String, dynamic> json) => _$RatingFromJson(json);

@override final  String id;
@override final  String bookingId;
@override final  int value;
 final  List<String> _labels;
@override@JsonKey() List<String> get labels {
  if (_labels is EqualUnmodifiableListView) return _labels;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_labels);
}

@override final  String? comment;
/// Nama penyewa disamarkan di daftar ulasan publik.
@override@JsonKey() final  bool anonymous;
/// Balasan mitra (satu per ulasan, boleh diubah/dikosongkan).
@override final  String? reply;
@override final  DateTime? repliedAt;
/// Moderasi admin: disembunyikan dari daftar publik (tetap tersimpan).
@override final  DateTime? hiddenAt;
@override final  String? hiddenReason;
@override final  DateTime createdAt;

/// Create a copy of Rating
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RatingCopyWith<_Rating> get copyWith => __$RatingCopyWithImpl<_Rating>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$RatingToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Rating&&(identical(other.id, id) || other.id == id)&&(identical(other.bookingId, bookingId) || other.bookingId == bookingId)&&(identical(other.value, value) || other.value == value)&&const DeepCollectionEquality().equals(other.labels, _labels)&&(identical(other.comment, comment) || other.comment == comment)&&(identical(other.anonymous, anonymous) || other.anonymous == anonymous)&&(identical(other.reply, reply) || other.reply == reply)&&(identical(other.repliedAt, repliedAt) || other.repliedAt == repliedAt)&&(identical(other.hiddenAt, hiddenAt) || other.hiddenAt == hiddenAt)&&(identical(other.hiddenReason, hiddenReason) || other.hiddenReason == hiddenReason)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,bookingId,value,const DeepCollectionEquality().hash(_labels),comment,anonymous,reply,repliedAt,hiddenAt,hiddenReason,createdAt);
}

@override
String toString() {
    return 'Rating(id: $id, bookingId: $bookingId, value: $value, labels: $labels, comment: $comment, anonymous: $anonymous, reply: $reply, repliedAt: $repliedAt, hiddenAt: $hiddenAt, hiddenReason: $hiddenReason, createdAt: $createdAt)';
}


}

/// @nodoc
abstract mixin class _$RatingCopyWith<$Res> implements $RatingCopyWith<$Res> {
  factory _$RatingCopyWith(_Rating value, $Res Function(_Rating) _then) = __$RatingCopyWithImpl;
@override @useResult
$Res call({
 String id, String bookingId, int value, List<String> labels, String? comment, bool anonymous, String? reply, DateTime? repliedAt, DateTime? hiddenAt, String? hiddenReason, DateTime createdAt
});




}
/// @nodoc
class __$RatingCopyWithImpl<$Res>
    implements _$RatingCopyWith<$Res> {
  __$RatingCopyWithImpl(this._self, this._then);

  final _Rating _self;
  final $Res Function(_Rating) _then;

/// Create a copy of Rating
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? bookingId = null,Object? value = null,Object? labels = null,Object? comment = freezed,Object? anonymous = null,Object? reply = freezed,Object? repliedAt = freezed,Object? hiddenAt = freezed,Object? hiddenReason = freezed,Object? createdAt = null,}) {
  return _then(_Rating(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,bookingId: null == bookingId ? _self.bookingId : bookingId // ignore: cast_nullable_to_non_nullable
as String,value: null == value ? _self.value : value // ignore: cast_nullable_to_non_nullable
as int,labels: null == labels ? _self._labels : labels // ignore: cast_nullable_to_non_nullable
as List<String>,comment: freezed == comment ? _self.comment : comment // ignore: cast_nullable_to_non_nullable
as String?,anonymous: null == anonymous ? _self.anonymous : anonymous // ignore: cast_nullable_to_non_nullable
as bool,reply: freezed == reply ? _self.reply : reply // ignore: cast_nullable_to_non_nullable
as String?,repliedAt: freezed == repliedAt ? _self.repliedAt : repliedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,hiddenAt: freezed == hiddenAt ? _self.hiddenAt : hiddenAt // ignore: cast_nullable_to_non_nullable
as DateTime?,hiddenReason: freezed == hiddenReason ? _self.hiddenReason : hiddenReason // ignore: cast_nullable_to_non_nullable
as String?,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}


/// @nodoc
mixin _$Dispute {

 String get id; String get bookingId; String get reporterId; UserRole get reporterRole; String get description; List<String> get evidencePaths; DisputeStatus get status; String? get partnerResponse; List<String> get partnerEvidencePaths; DateTime? get partnerRespondedAt; bool get respondOverdue; String? get renterResponse; List<String> get renterEvidencePaths; DateTime? get renterRespondedAt; int? get damagesRequested; int? get damagesAmount; int get damagesPaid; DateTime? get damagesDueAt; DateTime? get damagesOverdueAt; DateTime? get damagesWaivedAt; String? get damagesWaiveReason; DateTime? get damagesForwardedAt; String? get damagesForwardReference;/// Rekening mitra penerima ganti rugi, dikunci saat keputusan `damages`.
 String? get damagesRecipientBank; String? get damagesRecipientAccountNumber; String? get damagesRecipientAccountName;/// Versi QRIS yang dikunci saat keputusan `damages`.
 String? get damagesQrisVersionId; DisputeOutcome? get outcome; int? get partialRefundAmount; String? get adminNote; String? get adminId; DateTime get openedAt; DateTime? get resolvedAt;
/// Create a copy of Dispute
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DisputeCopyWith<Dispute> get copyWith => _$DisputeCopyWithImpl<Dispute>(this as Dispute, _$identity);

  /// Serializes this Dispute to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as Dispute;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Dispute&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.bookingId, _this.bookingId) || other.bookingId == _this.bookingId)&&(identical(other.reporterId, _this.reporterId) || other.reporterId == _this.reporterId)&&(identical(other.reporterRole, _this.reporterRole) || other.reporterRole == _this.reporterRole)&&(identical(other.description, _this.description) || other.description == _this.description)&&const DeepCollectionEquality().equals(other.evidencePaths, _this.evidencePaths)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.partnerResponse, _this.partnerResponse) || other.partnerResponse == _this.partnerResponse)&&const DeepCollectionEquality().equals(other.partnerEvidencePaths, _this.partnerEvidencePaths)&&(identical(other.partnerRespondedAt, _this.partnerRespondedAt) || other.partnerRespondedAt == _this.partnerRespondedAt)&&(identical(other.respondOverdue, _this.respondOverdue) || other.respondOverdue == _this.respondOverdue)&&(identical(other.renterResponse, _this.renterResponse) || other.renterResponse == _this.renterResponse)&&const DeepCollectionEquality().equals(other.renterEvidencePaths, _this.renterEvidencePaths)&&(identical(other.renterRespondedAt, _this.renterRespondedAt) || other.renterRespondedAt == _this.renterRespondedAt)&&(identical(other.damagesRequested, _this.damagesRequested) || other.damagesRequested == _this.damagesRequested)&&(identical(other.damagesAmount, _this.damagesAmount) || other.damagesAmount == _this.damagesAmount)&&(identical(other.damagesPaid, _this.damagesPaid) || other.damagesPaid == _this.damagesPaid)&&(identical(other.damagesDueAt, _this.damagesDueAt) || other.damagesDueAt == _this.damagesDueAt)&&(identical(other.damagesOverdueAt, _this.damagesOverdueAt) || other.damagesOverdueAt == _this.damagesOverdueAt)&&(identical(other.damagesWaivedAt, _this.damagesWaivedAt) || other.damagesWaivedAt == _this.damagesWaivedAt)&&(identical(other.damagesWaiveReason, _this.damagesWaiveReason) || other.damagesWaiveReason == _this.damagesWaiveReason)&&(identical(other.damagesForwardedAt, _this.damagesForwardedAt) || other.damagesForwardedAt == _this.damagesForwardedAt)&&(identical(other.damagesForwardReference, _this.damagesForwardReference) || other.damagesForwardReference == _this.damagesForwardReference)&&(identical(other.damagesRecipientBank, _this.damagesRecipientBank) || other.damagesRecipientBank == _this.damagesRecipientBank)&&(identical(other.damagesRecipientAccountNumber, _this.damagesRecipientAccountNumber) || other.damagesRecipientAccountNumber == _this.damagesRecipientAccountNumber)&&(identical(other.damagesRecipientAccountName, _this.damagesRecipientAccountName) || other.damagesRecipientAccountName == _this.damagesRecipientAccountName)&&(identical(other.damagesQrisVersionId, _this.damagesQrisVersionId) || other.damagesQrisVersionId == _this.damagesQrisVersionId)&&(identical(other.outcome, _this.outcome) || other.outcome == _this.outcome)&&(identical(other.partialRefundAmount, _this.partialRefundAmount) || other.partialRefundAmount == _this.partialRefundAmount)&&(identical(other.adminNote, _this.adminNote) || other.adminNote == _this.adminNote)&&(identical(other.adminId, _this.adminId) || other.adminId == _this.adminId)&&(identical(other.openedAt, _this.openedAt) || other.openedAt == _this.openedAt)&&(identical(other.resolvedAt, _this.resolvedAt) || other.resolvedAt == _this.resolvedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as Dispute;
  return Object.hashAll([runtimeType,_this.id,_this.bookingId,_this.reporterId,_this.reporterRole,_this.description,const DeepCollectionEquality().hash(_this.evidencePaths),_this.status,_this.partnerResponse,const DeepCollectionEquality().hash(_this.partnerEvidencePaths),_this.partnerRespondedAt,_this.respondOverdue,_this.renterResponse,const DeepCollectionEquality().hash(_this.renterEvidencePaths),_this.renterRespondedAt,_this.damagesRequested,_this.damagesAmount,_this.damagesPaid,_this.damagesDueAt,_this.damagesOverdueAt,_this.damagesWaivedAt,_this.damagesWaiveReason,_this.damagesForwardedAt,_this.damagesForwardReference,_this.damagesRecipientBank,_this.damagesRecipientAccountNumber,_this.damagesRecipientAccountName,_this.damagesQrisVersionId,_this.outcome,_this.partialRefundAmount,_this.adminNote,_this.adminId,_this.openedAt,_this.resolvedAt]);
}

@override
String toString() {
  final _this = this as Dispute;
  return 'Dispute(id: ${_this.id}, bookingId: ${_this.bookingId}, reporterId: ${_this.reporterId}, reporterRole: ${_this.reporterRole}, description: ${_this.description}, evidencePaths: ${_this.evidencePaths}, status: ${_this.status}, partnerResponse: ${_this.partnerResponse}, partnerEvidencePaths: ${_this.partnerEvidencePaths}, partnerRespondedAt: ${_this.partnerRespondedAt}, respondOverdue: ${_this.respondOverdue}, renterResponse: ${_this.renterResponse}, renterEvidencePaths: ${_this.renterEvidencePaths}, renterRespondedAt: ${_this.renterRespondedAt}, damagesRequested: ${_this.damagesRequested}, damagesAmount: ${_this.damagesAmount}, damagesPaid: ${_this.damagesPaid}, damagesDueAt: ${_this.damagesDueAt}, damagesOverdueAt: ${_this.damagesOverdueAt}, damagesWaivedAt: ${_this.damagesWaivedAt}, damagesWaiveReason: ${_this.damagesWaiveReason}, damagesForwardedAt: ${_this.damagesForwardedAt}, damagesForwardReference: ${_this.damagesForwardReference}, damagesRecipientBank: ${_this.damagesRecipientBank}, damagesRecipientAccountNumber: ${_this.damagesRecipientAccountNumber}, damagesRecipientAccountName: ${_this.damagesRecipientAccountName}, damagesQrisVersionId: ${_this.damagesQrisVersionId}, outcome: ${_this.outcome}, partialRefundAmount: ${_this.partialRefundAmount}, adminNote: ${_this.adminNote}, adminId: ${_this.adminId}, openedAt: ${_this.openedAt}, resolvedAt: ${_this.resolvedAt})';
}


}

/// @nodoc
abstract mixin class $DisputeCopyWith<$Res>  {
  factory $DisputeCopyWith(Dispute value, $Res Function(Dispute) _then) = _$DisputeCopyWithImpl;
@useResult
$Res call({
 String id, String bookingId, String reporterId, UserRole reporterRole, String description, List<String> evidencePaths, DisputeStatus status, String? partnerResponse, List<String> partnerEvidencePaths, DateTime? partnerRespondedAt, bool respondOverdue, String? renterResponse, List<String> renterEvidencePaths, DateTime? renterRespondedAt, int? damagesRequested, int? damagesAmount, int damagesPaid, DateTime? damagesDueAt, DateTime? damagesOverdueAt, DateTime? damagesWaivedAt, String? damagesWaiveReason, DateTime? damagesForwardedAt, String? damagesForwardReference, String? damagesRecipientBank, String? damagesRecipientAccountNumber, String? damagesRecipientAccountName, String? damagesQrisVersionId, DisputeOutcome? outcome, int? partialRefundAmount, String? adminNote, String? adminId, DateTime openedAt, DateTime? resolvedAt
});




}
/// @nodoc
class _$DisputeCopyWithImpl<$Res>
    implements $DisputeCopyWith<$Res> {
  _$DisputeCopyWithImpl(this._self, this._then);

  final Dispute _self;
  final $Res Function(Dispute) _then;

/// Create a copy of Dispute
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? bookingId = null,Object? reporterId = null,Object? reporterRole = null,Object? description = null,Object? evidencePaths = null,Object? status = null,Object? partnerResponse = freezed,Object? partnerEvidencePaths = null,Object? partnerRespondedAt = freezed,Object? respondOverdue = null,Object? renterResponse = freezed,Object? renterEvidencePaths = null,Object? renterRespondedAt = freezed,Object? damagesRequested = freezed,Object? damagesAmount = freezed,Object? damagesPaid = null,Object? damagesDueAt = freezed,Object? damagesOverdueAt = freezed,Object? damagesWaivedAt = freezed,Object? damagesWaiveReason = freezed,Object? damagesForwardedAt = freezed,Object? damagesForwardReference = freezed,Object? damagesRecipientBank = freezed,Object? damagesRecipientAccountNumber = freezed,Object? damagesRecipientAccountName = freezed,Object? damagesQrisVersionId = freezed,Object? outcome = freezed,Object? partialRefundAmount = freezed,Object? adminNote = freezed,Object? adminId = freezed,Object? openedAt = null,Object? resolvedAt = freezed,}) {
  return _then(Dispute(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,bookingId: null == bookingId ? _self.bookingId : bookingId // ignore: cast_nullable_to_non_nullable
as String,reporterId: null == reporterId ? _self.reporterId : reporterId // ignore: cast_nullable_to_non_nullable
as String,reporterRole: null == reporterRole ? _self.reporterRole : reporterRole // ignore: cast_nullable_to_non_nullable
as UserRole,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,evidencePaths: null == evidencePaths ? _self.evidencePaths : evidencePaths // ignore: cast_nullable_to_non_nullable
as List<String>,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as DisputeStatus,partnerResponse: freezed == partnerResponse ? _self.partnerResponse : partnerResponse // ignore: cast_nullable_to_non_nullable
as String?,partnerEvidencePaths: null == partnerEvidencePaths ? _self.partnerEvidencePaths : partnerEvidencePaths // ignore: cast_nullable_to_non_nullable
as List<String>,partnerRespondedAt: freezed == partnerRespondedAt ? _self.partnerRespondedAt : partnerRespondedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,respondOverdue: null == respondOverdue ? _self.respondOverdue : respondOverdue // ignore: cast_nullable_to_non_nullable
as bool,renterResponse: freezed == renterResponse ? _self.renterResponse : renterResponse // ignore: cast_nullable_to_non_nullable
as String?,renterEvidencePaths: null == renterEvidencePaths ? _self.renterEvidencePaths : renterEvidencePaths // ignore: cast_nullable_to_non_nullable
as List<String>,renterRespondedAt: freezed == renterRespondedAt ? _self.renterRespondedAt : renterRespondedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,damagesRequested: freezed == damagesRequested ? _self.damagesRequested : damagesRequested // ignore: cast_nullable_to_non_nullable
as int?,damagesAmount: freezed == damagesAmount ? _self.damagesAmount : damagesAmount // ignore: cast_nullable_to_non_nullable
as int?,damagesPaid: null == damagesPaid ? _self.damagesPaid : damagesPaid // ignore: cast_nullable_to_non_nullable
as int,damagesDueAt: freezed == damagesDueAt ? _self.damagesDueAt : damagesDueAt // ignore: cast_nullable_to_non_nullable
as DateTime?,damagesOverdueAt: freezed == damagesOverdueAt ? _self.damagesOverdueAt : damagesOverdueAt // ignore: cast_nullable_to_non_nullable
as DateTime?,damagesWaivedAt: freezed == damagesWaivedAt ? _self.damagesWaivedAt : damagesWaivedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,damagesWaiveReason: freezed == damagesWaiveReason ? _self.damagesWaiveReason : damagesWaiveReason // ignore: cast_nullable_to_non_nullable
as String?,damagesForwardedAt: freezed == damagesForwardedAt ? _self.damagesForwardedAt : damagesForwardedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,damagesForwardReference: freezed == damagesForwardReference ? _self.damagesForwardReference : damagesForwardReference // ignore: cast_nullable_to_non_nullable
as String?,damagesRecipientBank: freezed == damagesRecipientBank ? _self.damagesRecipientBank : damagesRecipientBank // ignore: cast_nullable_to_non_nullable
as String?,damagesRecipientAccountNumber: freezed == damagesRecipientAccountNumber ? _self.damagesRecipientAccountNumber : damagesRecipientAccountNumber // ignore: cast_nullable_to_non_nullable
as String?,damagesRecipientAccountName: freezed == damagesRecipientAccountName ? _self.damagesRecipientAccountName : damagesRecipientAccountName // ignore: cast_nullable_to_non_nullable
as String?,damagesQrisVersionId: freezed == damagesQrisVersionId ? _self.damagesQrisVersionId : damagesQrisVersionId // ignore: cast_nullable_to_non_nullable
as String?,outcome: freezed == outcome ? _self.outcome : outcome // ignore: cast_nullable_to_non_nullable
as DisputeOutcome?,partialRefundAmount: freezed == partialRefundAmount ? _self.partialRefundAmount : partialRefundAmount // ignore: cast_nullable_to_non_nullable
as int?,adminNote: freezed == adminNote ? _self.adminNote : adminNote // ignore: cast_nullable_to_non_nullable
as String?,adminId: freezed == adminId ? _self.adminId : adminId // ignore: cast_nullable_to_non_nullable
as String?,openedAt: null == openedAt ? _self.openedAt : openedAt // ignore: cast_nullable_to_non_nullable
as DateTime,resolvedAt: freezed == resolvedAt ? _self.resolvedAt : resolvedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [Dispute].
extension DisputePatterns on Dispute {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Dispute value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Dispute() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Dispute value)  $default,){
final _that = this;
switch (_that) {
case _Dispute():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Dispute value)?  $default,){
final _that = this;
switch (_that) {
case _Dispute() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String bookingId,  String reporterId,  UserRole reporterRole,  String description,  List<String> evidencePaths,  DisputeStatus status,  String? partnerResponse,  List<String> partnerEvidencePaths,  DateTime? partnerRespondedAt,  bool respondOverdue,  String? renterResponse,  List<String> renterEvidencePaths,  DateTime? renterRespondedAt,  int? damagesRequested,  int? damagesAmount,  int damagesPaid,  DateTime? damagesDueAt,  DateTime? damagesOverdueAt,  DateTime? damagesWaivedAt,  String? damagesWaiveReason,  DateTime? damagesForwardedAt,  String? damagesForwardReference,  String? damagesRecipientBank,  String? damagesRecipientAccountNumber,  String? damagesRecipientAccountName,  String? damagesQrisVersionId,  DisputeOutcome? outcome,  int? partialRefundAmount,  String? adminNote,  String? adminId,  DateTime openedAt,  DateTime? resolvedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Dispute() when $default != null:
return $default(_that.id,_that.bookingId,_that.reporterId,_that.reporterRole,_that.description,_that.evidencePaths,_that.status,_that.partnerResponse,_that.partnerEvidencePaths,_that.partnerRespondedAt,_that.respondOverdue,_that.renterResponse,_that.renterEvidencePaths,_that.renterRespondedAt,_that.damagesRequested,_that.damagesAmount,_that.damagesPaid,_that.damagesDueAt,_that.damagesOverdueAt,_that.damagesWaivedAt,_that.damagesWaiveReason,_that.damagesForwardedAt,_that.damagesForwardReference,_that.damagesRecipientBank,_that.damagesRecipientAccountNumber,_that.damagesRecipientAccountName,_that.damagesQrisVersionId,_that.outcome,_that.partialRefundAmount,_that.adminNote,_that.adminId,_that.openedAt,_that.resolvedAt);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String bookingId,  String reporterId,  UserRole reporterRole,  String description,  List<String> evidencePaths,  DisputeStatus status,  String? partnerResponse,  List<String> partnerEvidencePaths,  DateTime? partnerRespondedAt,  bool respondOverdue,  String? renterResponse,  List<String> renterEvidencePaths,  DateTime? renterRespondedAt,  int? damagesRequested,  int? damagesAmount,  int damagesPaid,  DateTime? damagesDueAt,  DateTime? damagesOverdueAt,  DateTime? damagesWaivedAt,  String? damagesWaiveReason,  DateTime? damagesForwardedAt,  String? damagesForwardReference,  String? damagesRecipientBank,  String? damagesRecipientAccountNumber,  String? damagesRecipientAccountName,  String? damagesQrisVersionId,  DisputeOutcome? outcome,  int? partialRefundAmount,  String? adminNote,  String? adminId,  DateTime openedAt,  DateTime? resolvedAt)  $default,) {final _that = this;
switch (_that) {
case _Dispute():
return $default(_that.id,_that.bookingId,_that.reporterId,_that.reporterRole,_that.description,_that.evidencePaths,_that.status,_that.partnerResponse,_that.partnerEvidencePaths,_that.partnerRespondedAt,_that.respondOverdue,_that.renterResponse,_that.renterEvidencePaths,_that.renterRespondedAt,_that.damagesRequested,_that.damagesAmount,_that.damagesPaid,_that.damagesDueAt,_that.damagesOverdueAt,_that.damagesWaivedAt,_that.damagesWaiveReason,_that.damagesForwardedAt,_that.damagesForwardReference,_that.damagesRecipientBank,_that.damagesRecipientAccountNumber,_that.damagesRecipientAccountName,_that.damagesQrisVersionId,_that.outcome,_that.partialRefundAmount,_that.adminNote,_that.adminId,_that.openedAt,_that.resolvedAt);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String bookingId,  String reporterId,  UserRole reporterRole,  String description,  List<String> evidencePaths,  DisputeStatus status,  String? partnerResponse,  List<String> partnerEvidencePaths,  DateTime? partnerRespondedAt,  bool respondOverdue,  String? renterResponse,  List<String> renterEvidencePaths,  DateTime? renterRespondedAt,  int? damagesRequested,  int? damagesAmount,  int damagesPaid,  DateTime? damagesDueAt,  DateTime? damagesOverdueAt,  DateTime? damagesWaivedAt,  String? damagesWaiveReason,  DateTime? damagesForwardedAt,  String? damagesForwardReference,  String? damagesRecipientBank,  String? damagesRecipientAccountNumber,  String? damagesRecipientAccountName,  String? damagesQrisVersionId,  DisputeOutcome? outcome,  int? partialRefundAmount,  String? adminNote,  String? adminId,  DateTime openedAt,  DateTime? resolvedAt)?  $default,) {final _that = this;
switch (_that) {
case _Dispute() when $default != null:
return $default(_that.id,_that.bookingId,_that.reporterId,_that.reporterRole,_that.description,_that.evidencePaths,_that.status,_that.partnerResponse,_that.partnerEvidencePaths,_that.partnerRespondedAt,_that.respondOverdue,_that.renterResponse,_that.renterEvidencePaths,_that.renterRespondedAt,_that.damagesRequested,_that.damagesAmount,_that.damagesPaid,_that.damagesDueAt,_that.damagesOverdueAt,_that.damagesWaivedAt,_that.damagesWaiveReason,_that.damagesForwardedAt,_that.damagesForwardReference,_that.damagesRecipientBank,_that.damagesRecipientAccountNumber,_that.damagesRecipientAccountName,_that.damagesQrisVersionId,_that.outcome,_that.partialRefundAmount,_that.adminNote,_that.adminId,_that.openedAt,_that.resolvedAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Dispute extends Dispute {
  const _Dispute({required this.id, required this.bookingId, required this.reporterId, required this.reporterRole, required this.description,  List<String> evidencePaths = const [], this.status = DisputeStatus.open, this.partnerResponse,  List<String> partnerEvidencePaths = const [], this.partnerRespondedAt, this.respondOverdue = false, this.renterResponse,  List<String> renterEvidencePaths = const [], this.renterRespondedAt, this.damagesRequested, this.damagesAmount, this.damagesPaid = 0, this.damagesDueAt, this.damagesOverdueAt, this.damagesWaivedAt, this.damagesWaiveReason, this.damagesForwardedAt, this.damagesForwardReference, this.damagesRecipientBank, this.damagesRecipientAccountNumber, this.damagesRecipientAccountName, this.damagesQrisVersionId, this.outcome, this.partialRefundAmount, this.adminNote, this.adminId, required this.openedAt, this.resolvedAt}): _evidencePaths = evidencePaths,_partnerEvidencePaths = partnerEvidencePaths,_renterEvidencePaths = renterEvidencePaths,super._();
  factory _Dispute.fromJson(Map<String, dynamic> json) => _$DisputeFromJson(json);

@override final  String id;
@override final  String bookingId;
@override final  String reporterId;
@override final  UserRole reporterRole;
@override final  String description;
 final  List<String> _evidencePaths;
@override@JsonKey() List<String> get evidencePaths {
  if (_evidencePaths is EqualUnmodifiableListView) return _evidencePaths;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_evidencePaths);
}

@override@JsonKey() final  DisputeStatus status;
@override final  String? partnerResponse;
 final  List<String> _partnerEvidencePaths;
@override@JsonKey() List<String> get partnerEvidencePaths {
  if (_partnerEvidencePaths is EqualUnmodifiableListView) return _partnerEvidencePaths;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_partnerEvidencePaths);
}

@override final  DateTime? partnerRespondedAt;
@override@JsonKey() final  bool respondOverdue;
@override final  String? renterResponse;
 final  List<String> _renterEvidencePaths;
@override@JsonKey() List<String> get renterEvidencePaths {
  if (_renterEvidencePaths is EqualUnmodifiableListView) return _renterEvidencePaths;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_renterEvidencePaths);
}

@override final  DateTime? renterRespondedAt;
@override final  int? damagesRequested;
@override final  int? damagesAmount;
@override@JsonKey() final  int damagesPaid;
@override final  DateTime? damagesDueAt;
@override final  DateTime? damagesOverdueAt;
@override final  DateTime? damagesWaivedAt;
@override final  String? damagesWaiveReason;
@override final  DateTime? damagesForwardedAt;
@override final  String? damagesForwardReference;
/// Rekening mitra penerima ganti rugi, dikunci saat keputusan `damages`.
@override final  String? damagesRecipientBank;
@override final  String? damagesRecipientAccountNumber;
@override final  String? damagesRecipientAccountName;
/// Versi QRIS yang dikunci saat keputusan `damages`.
@override final  String? damagesQrisVersionId;
@override final  DisputeOutcome? outcome;
@override final  int? partialRefundAmount;
@override final  String? adminNote;
@override final  String? adminId;
@override final  DateTime openedAt;
@override final  DateTime? resolvedAt;

/// Create a copy of Dispute
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DisputeCopyWith<_Dispute> get copyWith => __$DisputeCopyWithImpl<_Dispute>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$DisputeToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Dispute&&(identical(other.id, id) || other.id == id)&&(identical(other.bookingId, bookingId) || other.bookingId == bookingId)&&(identical(other.reporterId, reporterId) || other.reporterId == reporterId)&&(identical(other.reporterRole, reporterRole) || other.reporterRole == reporterRole)&&(identical(other.description, description) || other.description == description)&&const DeepCollectionEquality().equals(other.evidencePaths, _evidencePaths)&&(identical(other.status, status) || other.status == status)&&(identical(other.partnerResponse, partnerResponse) || other.partnerResponse == partnerResponse)&&const DeepCollectionEquality().equals(other.partnerEvidencePaths, _partnerEvidencePaths)&&(identical(other.partnerRespondedAt, partnerRespondedAt) || other.partnerRespondedAt == partnerRespondedAt)&&(identical(other.respondOverdue, respondOverdue) || other.respondOverdue == respondOverdue)&&(identical(other.renterResponse, renterResponse) || other.renterResponse == renterResponse)&&const DeepCollectionEquality().equals(other.renterEvidencePaths, _renterEvidencePaths)&&(identical(other.renterRespondedAt, renterRespondedAt) || other.renterRespondedAt == renterRespondedAt)&&(identical(other.damagesRequested, damagesRequested) || other.damagesRequested == damagesRequested)&&(identical(other.damagesAmount, damagesAmount) || other.damagesAmount == damagesAmount)&&(identical(other.damagesPaid, damagesPaid) || other.damagesPaid == damagesPaid)&&(identical(other.damagesDueAt, damagesDueAt) || other.damagesDueAt == damagesDueAt)&&(identical(other.damagesOverdueAt, damagesOverdueAt) || other.damagesOverdueAt == damagesOverdueAt)&&(identical(other.damagesWaivedAt, damagesWaivedAt) || other.damagesWaivedAt == damagesWaivedAt)&&(identical(other.damagesWaiveReason, damagesWaiveReason) || other.damagesWaiveReason == damagesWaiveReason)&&(identical(other.damagesForwardedAt, damagesForwardedAt) || other.damagesForwardedAt == damagesForwardedAt)&&(identical(other.damagesForwardReference, damagesForwardReference) || other.damagesForwardReference == damagesForwardReference)&&(identical(other.damagesRecipientBank, damagesRecipientBank) || other.damagesRecipientBank == damagesRecipientBank)&&(identical(other.damagesRecipientAccountNumber, damagesRecipientAccountNumber) || other.damagesRecipientAccountNumber == damagesRecipientAccountNumber)&&(identical(other.damagesRecipientAccountName, damagesRecipientAccountName) || other.damagesRecipientAccountName == damagesRecipientAccountName)&&(identical(other.damagesQrisVersionId, damagesQrisVersionId) || other.damagesQrisVersionId == damagesQrisVersionId)&&(identical(other.outcome, outcome) || other.outcome == outcome)&&(identical(other.partialRefundAmount, partialRefundAmount) || other.partialRefundAmount == partialRefundAmount)&&(identical(other.adminNote, adminNote) || other.adminNote == adminNote)&&(identical(other.adminId, adminId) || other.adminId == adminId)&&(identical(other.openedAt, openedAt) || other.openedAt == openedAt)&&(identical(other.resolvedAt, resolvedAt) || other.resolvedAt == resolvedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hashAll([runtimeType,id,bookingId,reporterId,reporterRole,description,const DeepCollectionEquality().hash(_evidencePaths),status,partnerResponse,const DeepCollectionEquality().hash(_partnerEvidencePaths),partnerRespondedAt,respondOverdue,renterResponse,const DeepCollectionEquality().hash(_renterEvidencePaths),renterRespondedAt,damagesRequested,damagesAmount,damagesPaid,damagesDueAt,damagesOverdueAt,damagesWaivedAt,damagesWaiveReason,damagesForwardedAt,damagesForwardReference,damagesRecipientBank,damagesRecipientAccountNumber,damagesRecipientAccountName,damagesQrisVersionId,outcome,partialRefundAmount,adminNote,adminId,openedAt,resolvedAt]);
}

@override
String toString() {
    return 'Dispute(id: $id, bookingId: $bookingId, reporterId: $reporterId, reporterRole: $reporterRole, description: $description, evidencePaths: $evidencePaths, status: $status, partnerResponse: $partnerResponse, partnerEvidencePaths: $partnerEvidencePaths, partnerRespondedAt: $partnerRespondedAt, respondOverdue: $respondOverdue, renterResponse: $renterResponse, renterEvidencePaths: $renterEvidencePaths, renterRespondedAt: $renterRespondedAt, damagesRequested: $damagesRequested, damagesAmount: $damagesAmount, damagesPaid: $damagesPaid, damagesDueAt: $damagesDueAt, damagesOverdueAt: $damagesOverdueAt, damagesWaivedAt: $damagesWaivedAt, damagesWaiveReason: $damagesWaiveReason, damagesForwardedAt: $damagesForwardedAt, damagesForwardReference: $damagesForwardReference, damagesRecipientBank: $damagesRecipientBank, damagesRecipientAccountNumber: $damagesRecipientAccountNumber, damagesRecipientAccountName: $damagesRecipientAccountName, damagesQrisVersionId: $damagesQrisVersionId, outcome: $outcome, partialRefundAmount: $partialRefundAmount, adminNote: $adminNote, adminId: $adminId, openedAt: $openedAt, resolvedAt: $resolvedAt)';
}


}

/// @nodoc
abstract mixin class _$DisputeCopyWith<$Res> implements $DisputeCopyWith<$Res> {
  factory _$DisputeCopyWith(_Dispute value, $Res Function(_Dispute) _then) = __$DisputeCopyWithImpl;
@override @useResult
$Res call({
 String id, String bookingId, String reporterId, UserRole reporterRole, String description, List<String> evidencePaths, DisputeStatus status, String? partnerResponse, List<String> partnerEvidencePaths, DateTime? partnerRespondedAt, bool respondOverdue, String? renterResponse, List<String> renterEvidencePaths, DateTime? renterRespondedAt, int? damagesRequested, int? damagesAmount, int damagesPaid, DateTime? damagesDueAt, DateTime? damagesOverdueAt, DateTime? damagesWaivedAt, String? damagesWaiveReason, DateTime? damagesForwardedAt, String? damagesForwardReference, String? damagesRecipientBank, String? damagesRecipientAccountNumber, String? damagesRecipientAccountName, String? damagesQrisVersionId, DisputeOutcome? outcome, int? partialRefundAmount, String? adminNote, String? adminId, DateTime openedAt, DateTime? resolvedAt
});




}
/// @nodoc
class __$DisputeCopyWithImpl<$Res>
    implements _$DisputeCopyWith<$Res> {
  __$DisputeCopyWithImpl(this._self, this._then);

  final _Dispute _self;
  final $Res Function(_Dispute) _then;

/// Create a copy of Dispute
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? bookingId = null,Object? reporterId = null,Object? reporterRole = null,Object? description = null,Object? evidencePaths = null,Object? status = null,Object? partnerResponse = freezed,Object? partnerEvidencePaths = null,Object? partnerRespondedAt = freezed,Object? respondOverdue = null,Object? renterResponse = freezed,Object? renterEvidencePaths = null,Object? renterRespondedAt = freezed,Object? damagesRequested = freezed,Object? damagesAmount = freezed,Object? damagesPaid = null,Object? damagesDueAt = freezed,Object? damagesOverdueAt = freezed,Object? damagesWaivedAt = freezed,Object? damagesWaiveReason = freezed,Object? damagesForwardedAt = freezed,Object? damagesForwardReference = freezed,Object? damagesRecipientBank = freezed,Object? damagesRecipientAccountNumber = freezed,Object? damagesRecipientAccountName = freezed,Object? damagesQrisVersionId = freezed,Object? outcome = freezed,Object? partialRefundAmount = freezed,Object? adminNote = freezed,Object? adminId = freezed,Object? openedAt = null,Object? resolvedAt = freezed,}) {
  return _then(_Dispute(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,bookingId: null == bookingId ? _self.bookingId : bookingId // ignore: cast_nullable_to_non_nullable
as String,reporterId: null == reporterId ? _self.reporterId : reporterId // ignore: cast_nullable_to_non_nullable
as String,reporterRole: null == reporterRole ? _self.reporterRole : reporterRole // ignore: cast_nullable_to_non_nullable
as UserRole,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,evidencePaths: null == evidencePaths ? _self._evidencePaths : evidencePaths // ignore: cast_nullable_to_non_nullable
as List<String>,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as DisputeStatus,partnerResponse: freezed == partnerResponse ? _self.partnerResponse : partnerResponse // ignore: cast_nullable_to_non_nullable
as String?,partnerEvidencePaths: null == partnerEvidencePaths ? _self._partnerEvidencePaths : partnerEvidencePaths // ignore: cast_nullable_to_non_nullable
as List<String>,partnerRespondedAt: freezed == partnerRespondedAt ? _self.partnerRespondedAt : partnerRespondedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,respondOverdue: null == respondOverdue ? _self.respondOverdue : respondOverdue // ignore: cast_nullable_to_non_nullable
as bool,renterResponse: freezed == renterResponse ? _self.renterResponse : renterResponse // ignore: cast_nullable_to_non_nullable
as String?,renterEvidencePaths: null == renterEvidencePaths ? _self._renterEvidencePaths : renterEvidencePaths // ignore: cast_nullable_to_non_nullable
as List<String>,renterRespondedAt: freezed == renterRespondedAt ? _self.renterRespondedAt : renterRespondedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,damagesRequested: freezed == damagesRequested ? _self.damagesRequested : damagesRequested // ignore: cast_nullable_to_non_nullable
as int?,damagesAmount: freezed == damagesAmount ? _self.damagesAmount : damagesAmount // ignore: cast_nullable_to_non_nullable
as int?,damagesPaid: null == damagesPaid ? _self.damagesPaid : damagesPaid // ignore: cast_nullable_to_non_nullable
as int,damagesDueAt: freezed == damagesDueAt ? _self.damagesDueAt : damagesDueAt // ignore: cast_nullable_to_non_nullable
as DateTime?,damagesOverdueAt: freezed == damagesOverdueAt ? _self.damagesOverdueAt : damagesOverdueAt // ignore: cast_nullable_to_non_nullable
as DateTime?,damagesWaivedAt: freezed == damagesWaivedAt ? _self.damagesWaivedAt : damagesWaivedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,damagesWaiveReason: freezed == damagesWaiveReason ? _self.damagesWaiveReason : damagesWaiveReason // ignore: cast_nullable_to_non_nullable
as String?,damagesForwardedAt: freezed == damagesForwardedAt ? _self.damagesForwardedAt : damagesForwardedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,damagesForwardReference: freezed == damagesForwardReference ? _self.damagesForwardReference : damagesForwardReference // ignore: cast_nullable_to_non_nullable
as String?,damagesRecipientBank: freezed == damagesRecipientBank ? _self.damagesRecipientBank : damagesRecipientBank // ignore: cast_nullable_to_non_nullable
as String?,damagesRecipientAccountNumber: freezed == damagesRecipientAccountNumber ? _self.damagesRecipientAccountNumber : damagesRecipientAccountNumber // ignore: cast_nullable_to_non_nullable
as String?,damagesRecipientAccountName: freezed == damagesRecipientAccountName ? _self.damagesRecipientAccountName : damagesRecipientAccountName // ignore: cast_nullable_to_non_nullable
as String?,damagesQrisVersionId: freezed == damagesQrisVersionId ? _self.damagesQrisVersionId : damagesQrisVersionId // ignore: cast_nullable_to_non_nullable
as String?,outcome: freezed == outcome ? _self.outcome : outcome // ignore: cast_nullable_to_non_nullable
as DisputeOutcome?,partialRefundAmount: freezed == partialRefundAmount ? _self.partialRefundAmount : partialRefundAmount // ignore: cast_nullable_to_non_nullable
as int?,adminNote: freezed == adminNote ? _self.adminNote : adminNote // ignore: cast_nullable_to_non_nullable
as String?,adminId: freezed == adminId ? _self.adminId : adminId // ignore: cast_nullable_to_non_nullable
as String?,openedAt: null == openedAt ? _self.openedAt : openedAt // ignore: cast_nullable_to_non_nullable
as DateTime,resolvedAt: freezed == resolvedAt ? _self.resolvedAt : resolvedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}


/// @nodoc
mixin _$RescheduleRequest {

 String get id; String get bookingId; DateTime get oldStartsAt; DateTime get oldEndsAt; DateTime get newStartsAt; DateTime get newEndsAt; DateTime get requestedAt; DateTime get responseDeadline; RescheduleStatus get status; DateTime? get respondedAt;
/// Create a copy of RescheduleRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RescheduleRequestCopyWith<RescheduleRequest> get copyWith => _$RescheduleRequestCopyWithImpl<RescheduleRequest>(this as RescheduleRequest, _$identity);

  /// Serializes this RescheduleRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as RescheduleRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RescheduleRequest&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.bookingId, _this.bookingId) || other.bookingId == _this.bookingId)&&(identical(other.oldStartsAt, _this.oldStartsAt) || other.oldStartsAt == _this.oldStartsAt)&&(identical(other.oldEndsAt, _this.oldEndsAt) || other.oldEndsAt == _this.oldEndsAt)&&(identical(other.newStartsAt, _this.newStartsAt) || other.newStartsAt == _this.newStartsAt)&&(identical(other.newEndsAt, _this.newEndsAt) || other.newEndsAt == _this.newEndsAt)&&(identical(other.requestedAt, _this.requestedAt) || other.requestedAt == _this.requestedAt)&&(identical(other.responseDeadline, _this.responseDeadline) || other.responseDeadline == _this.responseDeadline)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.respondedAt, _this.respondedAt) || other.respondedAt == _this.respondedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as RescheduleRequest;
  return Object.hash(runtimeType,_this.id,_this.bookingId,_this.oldStartsAt,_this.oldEndsAt,_this.newStartsAt,_this.newEndsAt,_this.requestedAt,_this.responseDeadline,_this.status,_this.respondedAt);
}

@override
String toString() {
  final _this = this as RescheduleRequest;
  return 'RescheduleRequest(id: ${_this.id}, bookingId: ${_this.bookingId}, oldStartsAt: ${_this.oldStartsAt}, oldEndsAt: ${_this.oldEndsAt}, newStartsAt: ${_this.newStartsAt}, newEndsAt: ${_this.newEndsAt}, requestedAt: ${_this.requestedAt}, responseDeadline: ${_this.responseDeadline}, status: ${_this.status}, respondedAt: ${_this.respondedAt})';
}


}

/// @nodoc
abstract mixin class $RescheduleRequestCopyWith<$Res>  {
  factory $RescheduleRequestCopyWith(RescheduleRequest value, $Res Function(RescheduleRequest) _then) = _$RescheduleRequestCopyWithImpl;
@useResult
$Res call({
 String id, String bookingId, DateTime oldStartsAt, DateTime oldEndsAt, DateTime newStartsAt, DateTime newEndsAt, DateTime requestedAt, DateTime responseDeadline, RescheduleStatus status, DateTime? respondedAt
});




}
/// @nodoc
class _$RescheduleRequestCopyWithImpl<$Res>
    implements $RescheduleRequestCopyWith<$Res> {
  _$RescheduleRequestCopyWithImpl(this._self, this._then);

  final RescheduleRequest _self;
  final $Res Function(RescheduleRequest) _then;

/// Create a copy of RescheduleRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? bookingId = null,Object? oldStartsAt = null,Object? oldEndsAt = null,Object? newStartsAt = null,Object? newEndsAt = null,Object? requestedAt = null,Object? responseDeadline = null,Object? status = null,Object? respondedAt = freezed,}) {
  return _then(RescheduleRequest(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,bookingId: null == bookingId ? _self.bookingId : bookingId // ignore: cast_nullable_to_non_nullable
as String,oldStartsAt: null == oldStartsAt ? _self.oldStartsAt : oldStartsAt // ignore: cast_nullable_to_non_nullable
as DateTime,oldEndsAt: null == oldEndsAt ? _self.oldEndsAt : oldEndsAt // ignore: cast_nullable_to_non_nullable
as DateTime,newStartsAt: null == newStartsAt ? _self.newStartsAt : newStartsAt // ignore: cast_nullable_to_non_nullable
as DateTime,newEndsAt: null == newEndsAt ? _self.newEndsAt : newEndsAt // ignore: cast_nullable_to_non_nullable
as DateTime,requestedAt: null == requestedAt ? _self.requestedAt : requestedAt // ignore: cast_nullable_to_non_nullable
as DateTime,responseDeadline: null == responseDeadline ? _self.responseDeadline : responseDeadline // ignore: cast_nullable_to_non_nullable
as DateTime,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as RescheduleStatus,respondedAt: freezed == respondedAt ? _self.respondedAt : respondedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [RescheduleRequest].
extension RescheduleRequestPatterns on RescheduleRequest {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _RescheduleRequest value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _RescheduleRequest() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _RescheduleRequest value)  $default,){
final _that = this;
switch (_that) {
case _RescheduleRequest():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _RescheduleRequest value)?  $default,){
final _that = this;
switch (_that) {
case _RescheduleRequest() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String bookingId,  DateTime oldStartsAt,  DateTime oldEndsAt,  DateTime newStartsAt,  DateTime newEndsAt,  DateTime requestedAt,  DateTime responseDeadline,  RescheduleStatus status,  DateTime? respondedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _RescheduleRequest() when $default != null:
return $default(_that.id,_that.bookingId,_that.oldStartsAt,_that.oldEndsAt,_that.newStartsAt,_that.newEndsAt,_that.requestedAt,_that.responseDeadline,_that.status,_that.respondedAt);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String bookingId,  DateTime oldStartsAt,  DateTime oldEndsAt,  DateTime newStartsAt,  DateTime newEndsAt,  DateTime requestedAt,  DateTime responseDeadline,  RescheduleStatus status,  DateTime? respondedAt)  $default,) {final _that = this;
switch (_that) {
case _RescheduleRequest():
return $default(_that.id,_that.bookingId,_that.oldStartsAt,_that.oldEndsAt,_that.newStartsAt,_that.newEndsAt,_that.requestedAt,_that.responseDeadline,_that.status,_that.respondedAt);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String bookingId,  DateTime oldStartsAt,  DateTime oldEndsAt,  DateTime newStartsAt,  DateTime newEndsAt,  DateTime requestedAt,  DateTime responseDeadline,  RescheduleStatus status,  DateTime? respondedAt)?  $default,) {final _that = this;
switch (_that) {
case _RescheduleRequest() when $default != null:
return $default(_that.id,_that.bookingId,_that.oldStartsAt,_that.oldEndsAt,_that.newStartsAt,_that.newEndsAt,_that.requestedAt,_that.responseDeadline,_that.status,_that.respondedAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _RescheduleRequest implements RescheduleRequest {
  const _RescheduleRequest({required this.id, required this.bookingId, required this.oldStartsAt, required this.oldEndsAt, required this.newStartsAt, required this.newEndsAt, required this.requestedAt, required this.responseDeadline, this.status = RescheduleStatus.pending, this.respondedAt});
  factory _RescheduleRequest.fromJson(Map<String, dynamic> json) => _$RescheduleRequestFromJson(json);

@override final  String id;
@override final  String bookingId;
@override final  DateTime oldStartsAt;
@override final  DateTime oldEndsAt;
@override final  DateTime newStartsAt;
@override final  DateTime newEndsAt;
@override final  DateTime requestedAt;
@override final  DateTime responseDeadline;
@override@JsonKey() final  RescheduleStatus status;
@override final  DateTime? respondedAt;

/// Create a copy of RescheduleRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RescheduleRequestCopyWith<_RescheduleRequest> get copyWith => __$RescheduleRequestCopyWithImpl<_RescheduleRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$RescheduleRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _RescheduleRequest&&(identical(other.id, id) || other.id == id)&&(identical(other.bookingId, bookingId) || other.bookingId == bookingId)&&(identical(other.oldStartsAt, oldStartsAt) || other.oldStartsAt == oldStartsAt)&&(identical(other.oldEndsAt, oldEndsAt) || other.oldEndsAt == oldEndsAt)&&(identical(other.newStartsAt, newStartsAt) || other.newStartsAt == newStartsAt)&&(identical(other.newEndsAt, newEndsAt) || other.newEndsAt == newEndsAt)&&(identical(other.requestedAt, requestedAt) || other.requestedAt == requestedAt)&&(identical(other.responseDeadline, responseDeadline) || other.responseDeadline == responseDeadline)&&(identical(other.status, status) || other.status == status)&&(identical(other.respondedAt, respondedAt) || other.respondedAt == respondedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,bookingId,oldStartsAt,oldEndsAt,newStartsAt,newEndsAt,requestedAt,responseDeadline,status,respondedAt);
}

@override
String toString() {
    return 'RescheduleRequest(id: $id, bookingId: $bookingId, oldStartsAt: $oldStartsAt, oldEndsAt: $oldEndsAt, newStartsAt: $newStartsAt, newEndsAt: $newEndsAt, requestedAt: $requestedAt, responseDeadline: $responseDeadline, status: $status, respondedAt: $respondedAt)';
}


}

/// @nodoc
abstract mixin class _$RescheduleRequestCopyWith<$Res> implements $RescheduleRequestCopyWith<$Res> {
  factory _$RescheduleRequestCopyWith(_RescheduleRequest value, $Res Function(_RescheduleRequest) _then) = __$RescheduleRequestCopyWithImpl;
@override @useResult
$Res call({
 String id, String bookingId, DateTime oldStartsAt, DateTime oldEndsAt, DateTime newStartsAt, DateTime newEndsAt, DateTime requestedAt, DateTime responseDeadline, RescheduleStatus status, DateTime? respondedAt
});




}
/// @nodoc
class __$RescheduleRequestCopyWithImpl<$Res>
    implements _$RescheduleRequestCopyWith<$Res> {
  __$RescheduleRequestCopyWithImpl(this._self, this._then);

  final _RescheduleRequest _self;
  final $Res Function(_RescheduleRequest) _then;

/// Create a copy of RescheduleRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? bookingId = null,Object? oldStartsAt = null,Object? oldEndsAt = null,Object? newStartsAt = null,Object? newEndsAt = null,Object? requestedAt = null,Object? responseDeadline = null,Object? status = null,Object? respondedAt = freezed,}) {
  return _then(_RescheduleRequest(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,bookingId: null == bookingId ? _self.bookingId : bookingId // ignore: cast_nullable_to_non_nullable
as String,oldStartsAt: null == oldStartsAt ? _self.oldStartsAt : oldStartsAt // ignore: cast_nullable_to_non_nullable
as DateTime,oldEndsAt: null == oldEndsAt ? _self.oldEndsAt : oldEndsAt // ignore: cast_nullable_to_non_nullable
as DateTime,newStartsAt: null == newStartsAt ? _self.newStartsAt : newStartsAt // ignore: cast_nullable_to_non_nullable
as DateTime,newEndsAt: null == newEndsAt ? _self.newEndsAt : newEndsAt // ignore: cast_nullable_to_non_nullable
as DateTime,requestedAt: null == requestedAt ? _self.requestedAt : requestedAt // ignore: cast_nullable_to_non_nullable
as DateTime,responseDeadline: null == responseDeadline ? _self.responseDeadline : responseDeadline // ignore: cast_nullable_to_non_nullable
as DateTime,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as RescheduleStatus,respondedAt: freezed == respondedAt ? _self.respondedAt : respondedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}


/// @nodoc
mixin _$RenterWarning {

 String get id; String get renterId; String get bookingId; String? get disputeId; RenterWarningReason get reason; DateTime get createdAt;
/// Create a copy of RenterWarning
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RenterWarningCopyWith<RenterWarning> get copyWith => _$RenterWarningCopyWithImpl<RenterWarning>(this as RenterWarning, _$identity);

  /// Serializes this RenterWarning to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as RenterWarning;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RenterWarning&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.renterId, _this.renterId) || other.renterId == _this.renterId)&&(identical(other.bookingId, _this.bookingId) || other.bookingId == _this.bookingId)&&(identical(other.disputeId, _this.disputeId) || other.disputeId == _this.disputeId)&&(identical(other.reason, _this.reason) || other.reason == _this.reason)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as RenterWarning;
  return Object.hash(runtimeType,_this.id,_this.renterId,_this.bookingId,_this.disputeId,_this.reason,_this.createdAt);
}

@override
String toString() {
  final _this = this as RenterWarning;
  return 'RenterWarning(id: ${_this.id}, renterId: ${_this.renterId}, bookingId: ${_this.bookingId}, disputeId: ${_this.disputeId}, reason: ${_this.reason}, createdAt: ${_this.createdAt})';
}


}

/// @nodoc
abstract mixin class $RenterWarningCopyWith<$Res>  {
  factory $RenterWarningCopyWith(RenterWarning value, $Res Function(RenterWarning) _then) = _$RenterWarningCopyWithImpl;
@useResult
$Res call({
 String id, String renterId, String bookingId, String? disputeId, RenterWarningReason reason, DateTime createdAt
});




}
/// @nodoc
class _$RenterWarningCopyWithImpl<$Res>
    implements $RenterWarningCopyWith<$Res> {
  _$RenterWarningCopyWithImpl(this._self, this._then);

  final RenterWarning _self;
  final $Res Function(RenterWarning) _then;

/// Create a copy of RenterWarning
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? renterId = null,Object? bookingId = null,Object? disputeId = freezed,Object? reason = null,Object? createdAt = null,}) {
  return _then(RenterWarning(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,renterId: null == renterId ? _self.renterId : renterId // ignore: cast_nullable_to_non_nullable
as String,bookingId: null == bookingId ? _self.bookingId : bookingId // ignore: cast_nullable_to_non_nullable
as String,disputeId: freezed == disputeId ? _self.disputeId : disputeId // ignore: cast_nullable_to_non_nullable
as String?,reason: null == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as RenterWarningReason,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [RenterWarning].
extension RenterWarningPatterns on RenterWarning {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _RenterWarning value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _RenterWarning() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _RenterWarning value)  $default,){
final _that = this;
switch (_that) {
case _RenterWarning():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _RenterWarning value)?  $default,){
final _that = this;
switch (_that) {
case _RenterWarning() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String renterId,  String bookingId,  String? disputeId,  RenterWarningReason reason,  DateTime createdAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _RenterWarning() when $default != null:
return $default(_that.id,_that.renterId,_that.bookingId,_that.disputeId,_that.reason,_that.createdAt);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String renterId,  String bookingId,  String? disputeId,  RenterWarningReason reason,  DateTime createdAt)  $default,) {final _that = this;
switch (_that) {
case _RenterWarning():
return $default(_that.id,_that.renterId,_that.bookingId,_that.disputeId,_that.reason,_that.createdAt);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String renterId,  String bookingId,  String? disputeId,  RenterWarningReason reason,  DateTime createdAt)?  $default,) {final _that = this;
switch (_that) {
case _RenterWarning() when $default != null:
return $default(_that.id,_that.renterId,_that.bookingId,_that.disputeId,_that.reason,_that.createdAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _RenterWarning implements RenterWarning {
  const _RenterWarning({required this.id, required this.renterId, required this.bookingId, this.disputeId, required this.reason, required this.createdAt});
  factory _RenterWarning.fromJson(Map<String, dynamic> json) => _$RenterWarningFromJson(json);

@override final  String id;
@override final  String renterId;
@override final  String bookingId;
@override final  String? disputeId;
@override final  RenterWarningReason reason;
@override final  DateTime createdAt;

/// Create a copy of RenterWarning
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RenterWarningCopyWith<_RenterWarning> get copyWith => __$RenterWarningCopyWithImpl<_RenterWarning>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$RenterWarningToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _RenterWarning&&(identical(other.id, id) || other.id == id)&&(identical(other.renterId, renterId) || other.renterId == renterId)&&(identical(other.bookingId, bookingId) || other.bookingId == bookingId)&&(identical(other.disputeId, disputeId) || other.disputeId == disputeId)&&(identical(other.reason, reason) || other.reason == reason)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,renterId,bookingId,disputeId,reason,createdAt);
}

@override
String toString() {
    return 'RenterWarning(id: $id, renterId: $renterId, bookingId: $bookingId, disputeId: $disputeId, reason: $reason, createdAt: $createdAt)';
}


}

/// @nodoc
abstract mixin class _$RenterWarningCopyWith<$Res> implements $RenterWarningCopyWith<$Res> {
  factory _$RenterWarningCopyWith(_RenterWarning value, $Res Function(_RenterWarning) _then) = __$RenterWarningCopyWithImpl;
@override @useResult
$Res call({
 String id, String renterId, String bookingId, String? disputeId, RenterWarningReason reason, DateTime createdAt
});




}
/// @nodoc
class __$RenterWarningCopyWithImpl<$Res>
    implements _$RenterWarningCopyWith<$Res> {
  __$RenterWarningCopyWithImpl(this._self, this._then);

  final _RenterWarning _self;
  final $Res Function(_RenterWarning) _then;

/// Create a copy of RenterWarning
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? renterId = null,Object? bookingId = null,Object? disputeId = freezed,Object? reason = null,Object? createdAt = null,}) {
  return _then(_RenterWarning(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,renterId: null == renterId ? _self.renterId : renterId // ignore: cast_nullable_to_non_nullable
as String,bookingId: null == bookingId ? _self.bookingId : bookingId // ignore: cast_nullable_to_non_nullable
as String,disputeId: freezed == disputeId ? _self.disputeId : disputeId // ignore: cast_nullable_to_non_nullable
as String?,reason: null == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as RenterWarningReason,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}


/// @nodoc
mixin _$PartnerPenalty {

 String get id; String get partnerId; String get bookingId; PenaltyReason get reason; DateTime get createdAt;
/// Create a copy of PartnerPenalty
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PartnerPenaltyCopyWith<PartnerPenalty> get copyWith => _$PartnerPenaltyCopyWithImpl<PartnerPenalty>(this as PartnerPenalty, _$identity);

  /// Serializes this PartnerPenalty to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as PartnerPenalty;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PartnerPenalty&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.partnerId, _this.partnerId) || other.partnerId == _this.partnerId)&&(identical(other.bookingId, _this.bookingId) || other.bookingId == _this.bookingId)&&(identical(other.reason, _this.reason) || other.reason == _this.reason)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as PartnerPenalty;
  return Object.hash(runtimeType,_this.id,_this.partnerId,_this.bookingId,_this.reason,_this.createdAt);
}

@override
String toString() {
  final _this = this as PartnerPenalty;
  return 'PartnerPenalty(id: ${_this.id}, partnerId: ${_this.partnerId}, bookingId: ${_this.bookingId}, reason: ${_this.reason}, createdAt: ${_this.createdAt})';
}


}

/// @nodoc
abstract mixin class $PartnerPenaltyCopyWith<$Res>  {
  factory $PartnerPenaltyCopyWith(PartnerPenalty value, $Res Function(PartnerPenalty) _then) = _$PartnerPenaltyCopyWithImpl;
@useResult
$Res call({
 String id, String partnerId, String bookingId, PenaltyReason reason, DateTime createdAt
});




}
/// @nodoc
class _$PartnerPenaltyCopyWithImpl<$Res>
    implements $PartnerPenaltyCopyWith<$Res> {
  _$PartnerPenaltyCopyWithImpl(this._self, this._then);

  final PartnerPenalty _self;
  final $Res Function(PartnerPenalty) _then;

/// Create a copy of PartnerPenalty
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? partnerId = null,Object? bookingId = null,Object? reason = null,Object? createdAt = null,}) {
  return _then(PartnerPenalty(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,partnerId: null == partnerId ? _self.partnerId : partnerId // ignore: cast_nullable_to_non_nullable
as String,bookingId: null == bookingId ? _self.bookingId : bookingId // ignore: cast_nullable_to_non_nullable
as String,reason: null == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as PenaltyReason,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [PartnerPenalty].
extension PartnerPenaltyPatterns on PartnerPenalty {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PartnerPenalty value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PartnerPenalty() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PartnerPenalty value)  $default,){
final _that = this;
switch (_that) {
case _PartnerPenalty():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PartnerPenalty value)?  $default,){
final _that = this;
switch (_that) {
case _PartnerPenalty() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String partnerId,  String bookingId,  PenaltyReason reason,  DateTime createdAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PartnerPenalty() when $default != null:
return $default(_that.id,_that.partnerId,_that.bookingId,_that.reason,_that.createdAt);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String partnerId,  String bookingId,  PenaltyReason reason,  DateTime createdAt)  $default,) {final _that = this;
switch (_that) {
case _PartnerPenalty():
return $default(_that.id,_that.partnerId,_that.bookingId,_that.reason,_that.createdAt);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String partnerId,  String bookingId,  PenaltyReason reason,  DateTime createdAt)?  $default,) {final _that = this;
switch (_that) {
case _PartnerPenalty() when $default != null:
return $default(_that.id,_that.partnerId,_that.bookingId,_that.reason,_that.createdAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _PartnerPenalty implements PartnerPenalty {
  const _PartnerPenalty({required this.id, required this.partnerId, required this.bookingId, required this.reason, required this.createdAt});
  factory _PartnerPenalty.fromJson(Map<String, dynamic> json) => _$PartnerPenaltyFromJson(json);

@override final  String id;
@override final  String partnerId;
@override final  String bookingId;
@override final  PenaltyReason reason;
@override final  DateTime createdAt;

/// Create a copy of PartnerPenalty
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PartnerPenaltyCopyWith<_PartnerPenalty> get copyWith => __$PartnerPenaltyCopyWithImpl<_PartnerPenalty>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PartnerPenaltyToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _PartnerPenalty&&(identical(other.id, id) || other.id == id)&&(identical(other.partnerId, partnerId) || other.partnerId == partnerId)&&(identical(other.bookingId, bookingId) || other.bookingId == bookingId)&&(identical(other.reason, reason) || other.reason == reason)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,partnerId,bookingId,reason,createdAt);
}

@override
String toString() {
    return 'PartnerPenalty(id: $id, partnerId: $partnerId, bookingId: $bookingId, reason: $reason, createdAt: $createdAt)';
}


}

/// @nodoc
abstract mixin class _$PartnerPenaltyCopyWith<$Res> implements $PartnerPenaltyCopyWith<$Res> {
  factory _$PartnerPenaltyCopyWith(_PartnerPenalty value, $Res Function(_PartnerPenalty) _then) = __$PartnerPenaltyCopyWithImpl;
@override @useResult
$Res call({
 String id, String partnerId, String bookingId, PenaltyReason reason, DateTime createdAt
});




}
/// @nodoc
class __$PartnerPenaltyCopyWithImpl<$Res>
    implements _$PartnerPenaltyCopyWith<$Res> {
  __$PartnerPenaltyCopyWithImpl(this._self, this._then);

  final _PartnerPenalty _self;
  final $Res Function(_PartnerPenalty) _then;

/// Create a copy of PartnerPenalty
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? partnerId = null,Object? bookingId = null,Object? reason = null,Object? createdAt = null,}) {
  return _then(_PartnerPenalty(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,partnerId: null == partnerId ? _self.partnerId : partnerId // ignore: cast_nullable_to_non_nullable
as String,bookingId: null == bookingId ? _self.bookingId : bookingId // ignore: cast_nullable_to_non_nullable
as String,reason: null == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as PenaltyReason,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}

/// @nodoc
mixin _$BookingView {

 Booking get booking; Venue get venue; Room get room; String get renterName; String get organizationName; List<Payment> get payments;/// Pembayaran ganti rugi sengketa (terpisah dari pembayaran booking).
 List<Payment> get damagesPayments; Cancellation? get cancellation; Payout? get payout; List<Dispute> get disputes; RescheduleRequest? get reschedule;/// Ulasan penyewa; null bila belum dinilai.
 Rating? get rating;/// Hanya terisi bila booking sudah lunas (kontak disembunyikan sebelumnya).
 VenueContact? get contact;
/// Create a copy of BookingView
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BookingViewCopyWith<BookingView> get copyWith => _$BookingViewCopyWithImpl<BookingView>(this as BookingView, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as BookingView;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BookingView&&(identical(other.booking, _this.booking) || other.booking == _this.booking)&&(identical(other.venue, _this.venue) || other.venue == _this.venue)&&(identical(other.room, _this.room) || other.room == _this.room)&&(identical(other.renterName, _this.renterName) || other.renterName == _this.renterName)&&(identical(other.organizationName, _this.organizationName) || other.organizationName == _this.organizationName)&&const DeepCollectionEquality().equals(other.payments, _this.payments)&&const DeepCollectionEquality().equals(other.damagesPayments, _this.damagesPayments)&&(identical(other.cancellation, _this.cancellation) || other.cancellation == _this.cancellation)&&(identical(other.payout, _this.payout) || other.payout == _this.payout)&&const DeepCollectionEquality().equals(other.disputes, _this.disputes)&&(identical(other.reschedule, _this.reschedule) || other.reschedule == _this.reschedule)&&(identical(other.rating, _this.rating) || other.rating == _this.rating)&&(identical(other.contact, _this.contact) || other.contact == _this.contact));
}


@override
int get hashCode {
  final _this = this as BookingView;
  return Object.hash(runtimeType,_this.booking,_this.venue,_this.room,_this.renterName,_this.organizationName,const DeepCollectionEquality().hash(_this.payments),const DeepCollectionEquality().hash(_this.damagesPayments),_this.cancellation,_this.payout,const DeepCollectionEquality().hash(_this.disputes),_this.reschedule,_this.rating,_this.contact);
}

@override
String toString() {
  final _this = this as BookingView;
  return 'BookingView(booking: ${_this.booking}, venue: ${_this.venue}, room: ${_this.room}, renterName: ${_this.renterName}, organizationName: ${_this.organizationName}, payments: ${_this.payments}, damagesPayments: ${_this.damagesPayments}, cancellation: ${_this.cancellation}, payout: ${_this.payout}, disputes: ${_this.disputes}, reschedule: ${_this.reschedule}, rating: ${_this.rating}, contact: ${_this.contact})';
}


}

/// @nodoc
abstract mixin class $BookingViewCopyWith<$Res>  {
  factory $BookingViewCopyWith(BookingView value, $Res Function(BookingView) _then) = _$BookingViewCopyWithImpl;
@useResult
$Res call({
 Booking booking, Venue venue, Room room, String renterName, String organizationName, List<Payment> payments, List<Payment> damagesPayments, Cancellation? cancellation, Payout? payout, List<Dispute> disputes, RescheduleRequest? reschedule, Rating? rating, VenueContact? contact
});


$BookingCopyWith<$Res> get booking;$VenueCopyWith<$Res> get venue;$RoomCopyWith<$Res> get room;$CancellationCopyWith<$Res>? get cancellation;$PayoutCopyWith<$Res>? get payout;$RescheduleRequestCopyWith<$Res>? get reschedule;$RatingCopyWith<$Res>? get rating;$VenueContactCopyWith<$Res>? get contact;

}
/// @nodoc
class _$BookingViewCopyWithImpl<$Res>
    implements $BookingViewCopyWith<$Res> {
  _$BookingViewCopyWithImpl(this._self, this._then);

  final BookingView _self;
  final $Res Function(BookingView) _then;

/// Create a copy of BookingView
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? booking = null,Object? venue = null,Object? room = null,Object? renterName = null,Object? organizationName = null,Object? payments = null,Object? damagesPayments = null,Object? cancellation = freezed,Object? payout = freezed,Object? disputes = null,Object? reschedule = freezed,Object? rating = freezed,Object? contact = freezed,}) {
  return _then(BookingView(
booking: null == booking ? _self.booking : booking // ignore: cast_nullable_to_non_nullable
as Booking,venue: null == venue ? _self.venue : venue // ignore: cast_nullable_to_non_nullable
as Venue,room: null == room ? _self.room : room // ignore: cast_nullable_to_non_nullable
as Room,renterName: null == renterName ? _self.renterName : renterName // ignore: cast_nullable_to_non_nullable
as String,organizationName: null == organizationName ? _self.organizationName : organizationName // ignore: cast_nullable_to_non_nullable
as String,payments: null == payments ? _self.payments : payments // ignore: cast_nullable_to_non_nullable
as List<Payment>,damagesPayments: null == damagesPayments ? _self.damagesPayments : damagesPayments // ignore: cast_nullable_to_non_nullable
as List<Payment>,cancellation: freezed == cancellation ? _self.cancellation : cancellation // ignore: cast_nullable_to_non_nullable
as Cancellation?,payout: freezed == payout ? _self.payout : payout // ignore: cast_nullable_to_non_nullable
as Payout?,disputes: null == disputes ? _self.disputes : disputes // ignore: cast_nullable_to_non_nullable
as List<Dispute>,reschedule: freezed == reschedule ? _self.reschedule : reschedule // ignore: cast_nullable_to_non_nullable
as RescheduleRequest?,rating: freezed == rating ? _self.rating : rating // ignore: cast_nullable_to_non_nullable
as Rating?,contact: freezed == contact ? _self.contact : contact // ignore: cast_nullable_to_non_nullable
as VenueContact?,
  ));
}
/// Create a copy of BookingView
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BookingCopyWith<$Res> get booking {
  
  return $BookingCopyWith<$Res>(_self.booking, (value) {
    return _then(_self.copyWith(booking: value));
  });
}/// Create a copy of BookingView
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$VenueCopyWith<$Res> get venue {
  
  return $VenueCopyWith<$Res>(_self.venue, (value) {
    return _then(_self.copyWith(venue: value));
  });
}/// Create a copy of BookingView
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$RoomCopyWith<$Res> get room {
  
  return $RoomCopyWith<$Res>(_self.room, (value) {
    return _then(_self.copyWith(room: value));
  });
}/// Create a copy of BookingView
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CancellationCopyWith<$Res>? get cancellation {
    if (_self.cancellation == null) {
    return null;
  }

  return $CancellationCopyWith<$Res>(_self.cancellation!, (value) {
    return _then(_self.copyWith(cancellation: value));
  });
}/// Create a copy of BookingView
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PayoutCopyWith<$Res>? get payout {
    if (_self.payout == null) {
    return null;
  }

  return $PayoutCopyWith<$Res>(_self.payout!, (value) {
    return _then(_self.copyWith(payout: value));
  });
}/// Create a copy of BookingView
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$RescheduleRequestCopyWith<$Res>? get reschedule {
    if (_self.reschedule == null) {
    return null;
  }

  return $RescheduleRequestCopyWith<$Res>(_self.reschedule!, (value) {
    return _then(_self.copyWith(reschedule: value));
  });
}/// Create a copy of BookingView
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$RatingCopyWith<$Res>? get rating {
    if (_self.rating == null) {
    return null;
  }

  return $RatingCopyWith<$Res>(_self.rating!, (value) {
    return _then(_self.copyWith(rating: value));
  });
}/// Create a copy of BookingView
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$VenueContactCopyWith<$Res>? get contact {
    if (_self.contact == null) {
    return null;
  }

  return $VenueContactCopyWith<$Res>(_self.contact!, (value) {
    return _then(_self.copyWith(contact: value));
  });
}
}


/// Adds pattern-matching-related methods to [BookingView].
extension BookingViewPatterns on BookingView {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _BookingView value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _BookingView() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _BookingView value)  $default,){
final _that = this;
switch (_that) {
case _BookingView():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _BookingView value)?  $default,){
final _that = this;
switch (_that) {
case _BookingView() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( Booking booking,  Venue venue,  Room room,  String renterName,  String organizationName,  List<Payment> payments,  List<Payment> damagesPayments,  Cancellation? cancellation,  Payout? payout,  List<Dispute> disputes,  RescheduleRequest? reschedule,  Rating? rating,  VenueContact? contact)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _BookingView() when $default != null:
return $default(_that.booking,_that.venue,_that.room,_that.renterName,_that.organizationName,_that.payments,_that.damagesPayments,_that.cancellation,_that.payout,_that.disputes,_that.reschedule,_that.rating,_that.contact);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( Booking booking,  Venue venue,  Room room,  String renterName,  String organizationName,  List<Payment> payments,  List<Payment> damagesPayments,  Cancellation? cancellation,  Payout? payout,  List<Dispute> disputes,  RescheduleRequest? reschedule,  Rating? rating,  VenueContact? contact)  $default,) {final _that = this;
switch (_that) {
case _BookingView():
return $default(_that.booking,_that.venue,_that.room,_that.renterName,_that.organizationName,_that.payments,_that.damagesPayments,_that.cancellation,_that.payout,_that.disputes,_that.reschedule,_that.rating,_that.contact);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( Booking booking,  Venue venue,  Room room,  String renterName,  String organizationName,  List<Payment> payments,  List<Payment> damagesPayments,  Cancellation? cancellation,  Payout? payout,  List<Dispute> disputes,  RescheduleRequest? reschedule,  Rating? rating,  VenueContact? contact)?  $default,) {final _that = this;
switch (_that) {
case _BookingView() when $default != null:
return $default(_that.booking,_that.venue,_that.room,_that.renterName,_that.organizationName,_that.payments,_that.damagesPayments,_that.cancellation,_that.payout,_that.disputes,_that.reschedule,_that.rating,_that.contact);case _:
  return null;

}
}

}

/// @nodoc


class _BookingView extends BookingView {
  const _BookingView({required this.booking, required this.venue, required this.room, required this.renterName, required this.organizationName,  List<Payment> payments = const [],  List<Payment> damagesPayments = const [], this.cancellation, this.payout,  List<Dispute> disputes = const [], this.reschedule, this.rating, this.contact}): _payments = payments,_damagesPayments = damagesPayments,_disputes = disputes,super._();
  

@override final  Booking booking;
@override final  Venue venue;
@override final  Room room;
@override final  String renterName;
@override final  String organizationName;
 final  List<Payment> _payments;
@override@JsonKey() List<Payment> get payments {
  if (_payments is EqualUnmodifiableListView) return _payments;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_payments);
}

/// Pembayaran ganti rugi sengketa (terpisah dari pembayaran booking).
 final  List<Payment> _damagesPayments;
/// Pembayaran ganti rugi sengketa (terpisah dari pembayaran booking).
@override@JsonKey() List<Payment> get damagesPayments {
  if (_damagesPayments is EqualUnmodifiableListView) return _damagesPayments;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_damagesPayments);
}

@override final  Cancellation? cancellation;
@override final  Payout? payout;
 final  List<Dispute> _disputes;
@override@JsonKey() List<Dispute> get disputes {
  if (_disputes is EqualUnmodifiableListView) return _disputes;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_disputes);
}

@override final  RescheduleRequest? reschedule;
/// Ulasan penyewa; null bila belum dinilai.
@override final  Rating? rating;
/// Hanya terisi bila booking sudah lunas (kontak disembunyikan sebelumnya).
@override final  VenueContact? contact;

/// Create a copy of BookingView
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BookingViewCopyWith<_BookingView> get copyWith => __$BookingViewCopyWithImpl<_BookingView>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _BookingView&&(identical(other.booking, booking) || other.booking == booking)&&(identical(other.venue, venue) || other.venue == venue)&&(identical(other.room, room) || other.room == room)&&(identical(other.renterName, renterName) || other.renterName == renterName)&&(identical(other.organizationName, organizationName) || other.organizationName == organizationName)&&const DeepCollectionEquality().equals(other.payments, _payments)&&const DeepCollectionEquality().equals(other.damagesPayments, _damagesPayments)&&(identical(other.cancellation, cancellation) || other.cancellation == cancellation)&&(identical(other.payout, payout) || other.payout == payout)&&const DeepCollectionEquality().equals(other.disputes, _disputes)&&(identical(other.reschedule, reschedule) || other.reschedule == reschedule)&&(identical(other.rating, rating) || other.rating == rating)&&(identical(other.contact, contact) || other.contact == contact));
}


@override
int get hashCode {
    return Object.hash(runtimeType,booking,venue,room,renterName,organizationName,const DeepCollectionEquality().hash(_payments),const DeepCollectionEquality().hash(_damagesPayments),cancellation,payout,const DeepCollectionEquality().hash(_disputes),reschedule,rating,contact);
}

@override
String toString() {
    return 'BookingView(booking: $booking, venue: $venue, room: $room, renterName: $renterName, organizationName: $organizationName, payments: $payments, damagesPayments: $damagesPayments, cancellation: $cancellation, payout: $payout, disputes: $disputes, reschedule: $reschedule, rating: $rating, contact: $contact)';
}


}

/// @nodoc
abstract mixin class _$BookingViewCopyWith<$Res> implements $BookingViewCopyWith<$Res> {
  factory _$BookingViewCopyWith(_BookingView value, $Res Function(_BookingView) _then) = __$BookingViewCopyWithImpl;
@override @useResult
$Res call({
 Booking booking, Venue venue, Room room, String renterName, String organizationName, List<Payment> payments, List<Payment> damagesPayments, Cancellation? cancellation, Payout? payout, List<Dispute> disputes, RescheduleRequest? reschedule, Rating? rating, VenueContact? contact
});


@override $BookingCopyWith<$Res> get booking;@override $VenueCopyWith<$Res> get venue;@override $RoomCopyWith<$Res> get room;@override $CancellationCopyWith<$Res>? get cancellation;@override $PayoutCopyWith<$Res>? get payout;@override $RescheduleRequestCopyWith<$Res>? get reschedule;@override $RatingCopyWith<$Res>? get rating;@override $VenueContactCopyWith<$Res>? get contact;

}
/// @nodoc
class __$BookingViewCopyWithImpl<$Res>
    implements _$BookingViewCopyWith<$Res> {
  __$BookingViewCopyWithImpl(this._self, this._then);

  final _BookingView _self;
  final $Res Function(_BookingView) _then;

/// Create a copy of BookingView
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? booking = null,Object? venue = null,Object? room = null,Object? renterName = null,Object? organizationName = null,Object? payments = null,Object? damagesPayments = null,Object? cancellation = freezed,Object? payout = freezed,Object? disputes = null,Object? reschedule = freezed,Object? rating = freezed,Object? contact = freezed,}) {
  return _then(_BookingView(
booking: null == booking ? _self.booking : booking // ignore: cast_nullable_to_non_nullable
as Booking,venue: null == venue ? _self.venue : venue // ignore: cast_nullable_to_non_nullable
as Venue,room: null == room ? _self.room : room // ignore: cast_nullable_to_non_nullable
as Room,renterName: null == renterName ? _self.renterName : renterName // ignore: cast_nullable_to_non_nullable
as String,organizationName: null == organizationName ? _self.organizationName : organizationName // ignore: cast_nullable_to_non_nullable
as String,payments: null == payments ? _self._payments : payments // ignore: cast_nullable_to_non_nullable
as List<Payment>,damagesPayments: null == damagesPayments ? _self._damagesPayments : damagesPayments // ignore: cast_nullable_to_non_nullable
as List<Payment>,cancellation: freezed == cancellation ? _self.cancellation : cancellation // ignore: cast_nullable_to_non_nullable
as Cancellation?,payout: freezed == payout ? _self.payout : payout // ignore: cast_nullable_to_non_nullable
as Payout?,disputes: null == disputes ? _self._disputes : disputes // ignore: cast_nullable_to_non_nullable
as List<Dispute>,reschedule: freezed == reschedule ? _self.reschedule : reschedule // ignore: cast_nullable_to_non_nullable
as RescheduleRequest?,rating: freezed == rating ? _self.rating : rating // ignore: cast_nullable_to_non_nullable
as Rating?,contact: freezed == contact ? _self.contact : contact // ignore: cast_nullable_to_non_nullable
as VenueContact?,
  ));
}

/// Create a copy of BookingView
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BookingCopyWith<$Res> get booking {
  
  return $BookingCopyWith<$Res>(_self.booking, (value) {
    return _then(_self.copyWith(booking: value));
  });
}/// Create a copy of BookingView
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$VenueCopyWith<$Res> get venue {
  
  return $VenueCopyWith<$Res>(_self.venue, (value) {
    return _then(_self.copyWith(venue: value));
  });
}/// Create a copy of BookingView
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$RoomCopyWith<$Res> get room {
  
  return $RoomCopyWith<$Res>(_self.room, (value) {
    return _then(_self.copyWith(room: value));
  });
}/// Create a copy of BookingView
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CancellationCopyWith<$Res>? get cancellation {
    if (_self.cancellation == null) {
    return null;
  }

  return $CancellationCopyWith<$Res>(_self.cancellation!, (value) {
    return _then(_self.copyWith(cancellation: value));
  });
}/// Create a copy of BookingView
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PayoutCopyWith<$Res>? get payout {
    if (_self.payout == null) {
    return null;
  }

  return $PayoutCopyWith<$Res>(_self.payout!, (value) {
    return _then(_self.copyWith(payout: value));
  });
}/// Create a copy of BookingView
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$RescheduleRequestCopyWith<$Res>? get reschedule {
    if (_self.reschedule == null) {
    return null;
  }

  return $RescheduleRequestCopyWith<$Res>(_self.reschedule!, (value) {
    return _then(_self.copyWith(reschedule: value));
  });
}/// Create a copy of BookingView
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$RatingCopyWith<$Res>? get rating {
    if (_self.rating == null) {
    return null;
  }

  return $RatingCopyWith<$Res>(_self.rating!, (value) {
    return _then(_self.copyWith(rating: value));
  });
}/// Create a copy of BookingView
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$VenueContactCopyWith<$Res>? get contact {
    if (_self.contact == null) {
    return null;
  }

  return $VenueContactCopyWith<$Res>(_self.contact!, (value) {
    return _then(_self.copyWith(contact: value));
  });
}
}

// dart format on
