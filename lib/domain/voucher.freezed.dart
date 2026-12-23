// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'voucher.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$Voucher {

 String get id; String get code;/// Judul yang dilihat admin dan penyewa.
 String get name; VoucherKind get kind;/// Rupiah ([VoucherKind.amount]) atau persen 1–99.
 int get value;/// Batas rupiah, hanya untuk persen.
 int? get maxDiscount; bool get newUsersOnly; bool get active;/// Masa berlaku; keduanya null = tanpa batas waktu.
 DateTime? get startsAt; DateTime? get endsAt;/// Harus dipakai paling lambat sekian hari setelah diklaim; null = bebas.
 int? get useWithinDays;/// Minimum sewa + min. order; null = tanpa minimum.
 int? get minSpend;/// Jumlah klaim maksimum; null = tanpa batas.
 int? get quota;/// Terisi = dihapus admin; datanya disimpan untuk booking lama.
 DateTime? get deletedAt;
/// Create a copy of Voucher
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$VoucherCopyWith<Voucher> get copyWith => _$VoucherCopyWithImpl<Voucher>(this as Voucher, _$identity);

  /// Serializes this Voucher to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as Voucher;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Voucher&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.code, _this.code) || other.code == _this.code)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.kind, _this.kind) || other.kind == _this.kind)&&(identical(other.value, _this.value) || other.value == _this.value)&&(identical(other.maxDiscount, _this.maxDiscount) || other.maxDiscount == _this.maxDiscount)&&(identical(other.newUsersOnly, _this.newUsersOnly) || other.newUsersOnly == _this.newUsersOnly)&&(identical(other.active, _this.active) || other.active == _this.active)&&(identical(other.startsAt, _this.startsAt) || other.startsAt == _this.startsAt)&&(identical(other.endsAt, _this.endsAt) || other.endsAt == _this.endsAt)&&(identical(other.useWithinDays, _this.useWithinDays) || other.useWithinDays == _this.useWithinDays)&&(identical(other.minSpend, _this.minSpend) || other.minSpend == _this.minSpend)&&(identical(other.quota, _this.quota) || other.quota == _this.quota)&&(identical(other.deletedAt, _this.deletedAt) || other.deletedAt == _this.deletedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as Voucher;
  return Object.hash(runtimeType,_this.id,_this.code,_this.name,_this.kind,_this.value,_this.maxDiscount,_this.newUsersOnly,_this.active,_this.startsAt,_this.endsAt,_this.useWithinDays,_this.minSpend,_this.quota,_this.deletedAt);
}

@override
String toString() {
  final _this = this as Voucher;
  return 'Voucher(id: ${_this.id}, code: ${_this.code}, name: ${_this.name}, kind: ${_this.kind}, value: ${_this.value}, maxDiscount: ${_this.maxDiscount}, newUsersOnly: ${_this.newUsersOnly}, active: ${_this.active}, startsAt: ${_this.startsAt}, endsAt: ${_this.endsAt}, useWithinDays: ${_this.useWithinDays}, minSpend: ${_this.minSpend}, quota: ${_this.quota}, deletedAt: ${_this.deletedAt})';
}


}

/// @nodoc
abstract mixin class $VoucherCopyWith<$Res>  {
  factory $VoucherCopyWith(Voucher value, $Res Function(Voucher) _then) = _$VoucherCopyWithImpl;
@useResult
$Res call({
 String id, String code, String name, VoucherKind kind, int value, int? maxDiscount, bool newUsersOnly, bool active, DateTime? startsAt, DateTime? endsAt, int? useWithinDays, int? minSpend, int? quota, DateTime? deletedAt
});




}
/// @nodoc
class _$VoucherCopyWithImpl<$Res>
    implements $VoucherCopyWith<$Res> {
  _$VoucherCopyWithImpl(this._self, this._then);

  final Voucher _self;
  final $Res Function(Voucher) _then;

/// Create a copy of Voucher
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? code = null,Object? name = null,Object? kind = null,Object? value = null,Object? maxDiscount = freezed,Object? newUsersOnly = null,Object? active = null,Object? startsAt = freezed,Object? endsAt = freezed,Object? useWithinDays = freezed,Object? minSpend = freezed,Object? quota = freezed,Object? deletedAt = freezed,}) {
  return _then(Voucher(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as VoucherKind,value: null == value ? _self.value : value // ignore: cast_nullable_to_non_nullable
as int,maxDiscount: freezed == maxDiscount ? _self.maxDiscount : maxDiscount // ignore: cast_nullable_to_non_nullable
as int?,newUsersOnly: null == newUsersOnly ? _self.newUsersOnly : newUsersOnly // ignore: cast_nullable_to_non_nullable
as bool,active: null == active ? _self.active : active // ignore: cast_nullable_to_non_nullable
as bool,startsAt: freezed == startsAt ? _self.startsAt : startsAt // ignore: cast_nullable_to_non_nullable
as DateTime?,endsAt: freezed == endsAt ? _self.endsAt : endsAt // ignore: cast_nullable_to_non_nullable
as DateTime?,useWithinDays: freezed == useWithinDays ? _self.useWithinDays : useWithinDays // ignore: cast_nullable_to_non_nullable
as int?,minSpend: freezed == minSpend ? _self.minSpend : minSpend // ignore: cast_nullable_to_non_nullable
as int?,quota: freezed == quota ? _self.quota : quota // ignore: cast_nullable_to_non_nullable
as int?,deletedAt: freezed == deletedAt ? _self.deletedAt : deletedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [Voucher].
extension VoucherPatterns on Voucher {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Voucher value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Voucher() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Voucher value)  $default,){
final _that = this;
switch (_that) {
case _Voucher():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Voucher value)?  $default,){
final _that = this;
switch (_that) {
case _Voucher() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String code,  String name,  VoucherKind kind,  int value,  int? maxDiscount,  bool newUsersOnly,  bool active,  DateTime? startsAt,  DateTime? endsAt,  int? useWithinDays,  int? minSpend,  int? quota,  DateTime? deletedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Voucher() when $default != null:
return $default(_that.id,_that.code,_that.name,_that.kind,_that.value,_that.maxDiscount,_that.newUsersOnly,_that.active,_that.startsAt,_that.endsAt,_that.useWithinDays,_that.minSpend,_that.quota,_that.deletedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String code,  String name,  VoucherKind kind,  int value,  int? maxDiscount,  bool newUsersOnly,  bool active,  DateTime? startsAt,  DateTime? endsAt,  int? useWithinDays,  int? minSpend,  int? quota,  DateTime? deletedAt)  $default,) {final _that = this;
switch (_that) {
case _Voucher():
return $default(_that.id,_that.code,_that.name,_that.kind,_that.value,_that.maxDiscount,_that.newUsersOnly,_that.active,_that.startsAt,_that.endsAt,_that.useWithinDays,_that.minSpend,_that.quota,_that.deletedAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String code,  String name,  VoucherKind kind,  int value,  int? maxDiscount,  bool newUsersOnly,  bool active,  DateTime? startsAt,  DateTime? endsAt,  int? useWithinDays,  int? minSpend,  int? quota,  DateTime? deletedAt)?  $default,) {final _that = this;
switch (_that) {
case _Voucher() when $default != null:
return $default(_that.id,_that.code,_that.name,_that.kind,_that.value,_that.maxDiscount,_that.newUsersOnly,_that.active,_that.startsAt,_that.endsAt,_that.useWithinDays,_that.minSpend,_that.quota,_that.deletedAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Voucher extends Voucher {
  const _Voucher({required this.id, required this.code, required this.name, required this.kind, required this.value, this.maxDiscount, this.newUsersOnly = false, this.active = true, this.startsAt, this.endsAt, this.useWithinDays, this.minSpend, this.quota, this.deletedAt}): super._();
  factory _Voucher.fromJson(Map<String, dynamic> json) => _$VoucherFromJson(json);

@override final  String id;
@override final  String code;
/// Judul yang dilihat admin dan penyewa.
@override final  String name;
@override final  VoucherKind kind;
/// Rupiah ([VoucherKind.amount]) atau persen 1–99.
@override final  int value;
/// Batas rupiah, hanya untuk persen.
@override final  int? maxDiscount;
@override@JsonKey() final  bool newUsersOnly;
@override@JsonKey() final  bool active;
/// Masa berlaku; keduanya null = tanpa batas waktu.
@override final  DateTime? startsAt;
@override final  DateTime? endsAt;
/// Harus dipakai paling lambat sekian hari setelah diklaim; null = bebas.
@override final  int? useWithinDays;
/// Minimum sewa + min. order; null = tanpa minimum.
@override final  int? minSpend;
/// Jumlah klaim maksimum; null = tanpa batas.
@override final  int? quota;
/// Terisi = dihapus admin; datanya disimpan untuk booking lama.
@override final  DateTime? deletedAt;

/// Create a copy of Voucher
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$VoucherCopyWith<_Voucher> get copyWith => __$VoucherCopyWithImpl<_Voucher>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$VoucherToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Voucher&&(identical(other.id, id) || other.id == id)&&(identical(other.code, code) || other.code == code)&&(identical(other.name, name) || other.name == name)&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.value, value) || other.value == value)&&(identical(other.maxDiscount, maxDiscount) || other.maxDiscount == maxDiscount)&&(identical(other.newUsersOnly, newUsersOnly) || other.newUsersOnly == newUsersOnly)&&(identical(other.active, active) || other.active == active)&&(identical(other.startsAt, startsAt) || other.startsAt == startsAt)&&(identical(other.endsAt, endsAt) || other.endsAt == endsAt)&&(identical(other.useWithinDays, useWithinDays) || other.useWithinDays == useWithinDays)&&(identical(other.minSpend, minSpend) || other.minSpend == minSpend)&&(identical(other.quota, quota) || other.quota == quota)&&(identical(other.deletedAt, deletedAt) || other.deletedAt == deletedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,code,name,kind,value,maxDiscount,newUsersOnly,active,startsAt,endsAt,useWithinDays,minSpend,quota,deletedAt);
}

@override
String toString() {
    return 'Voucher(id: $id, code: $code, name: $name, kind: $kind, value: $value, maxDiscount: $maxDiscount, newUsersOnly: $newUsersOnly, active: $active, startsAt: $startsAt, endsAt: $endsAt, useWithinDays: $useWithinDays, minSpend: $minSpend, quota: $quota, deletedAt: $deletedAt)';
}


}

/// @nodoc
abstract mixin class _$VoucherCopyWith<$Res> implements $VoucherCopyWith<$Res> {
  factory _$VoucherCopyWith(_Voucher value, $Res Function(_Voucher) _then) = __$VoucherCopyWithImpl;
@override @useResult
$Res call({
 String id, String code, String name, VoucherKind kind, int value, int? maxDiscount, bool newUsersOnly, bool active, DateTime? startsAt, DateTime? endsAt, int? useWithinDays, int? minSpend, int? quota, DateTime? deletedAt
});




}
/// @nodoc
class __$VoucherCopyWithImpl<$Res>
    implements _$VoucherCopyWith<$Res> {
  __$VoucherCopyWithImpl(this._self, this._then);

  final _Voucher _self;
  final $Res Function(_Voucher) _then;

/// Create a copy of Voucher
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? code = null,Object? name = null,Object? kind = null,Object? value = null,Object? maxDiscount = freezed,Object? newUsersOnly = null,Object? active = null,Object? startsAt = freezed,Object? endsAt = freezed,Object? useWithinDays = freezed,Object? minSpend = freezed,Object? quota = freezed,Object? deletedAt = freezed,}) {
  return _then(_Voucher(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as VoucherKind,value: null == value ? _self.value : value // ignore: cast_nullable_to_non_nullable
as int,maxDiscount: freezed == maxDiscount ? _self.maxDiscount : maxDiscount // ignore: cast_nullable_to_non_nullable
as int?,newUsersOnly: null == newUsersOnly ? _self.newUsersOnly : newUsersOnly // ignore: cast_nullable_to_non_nullable
as bool,active: null == active ? _self.active : active // ignore: cast_nullable_to_non_nullable
as bool,startsAt: freezed == startsAt ? _self.startsAt : startsAt // ignore: cast_nullable_to_non_nullable
as DateTime?,endsAt: freezed == endsAt ? _self.endsAt : endsAt // ignore: cast_nullable_to_non_nullable
as DateTime?,useWithinDays: freezed == useWithinDays ? _self.useWithinDays : useWithinDays // ignore: cast_nullable_to_non_nullable
as int?,minSpend: freezed == minSpend ? _self.minSpend : minSpend // ignore: cast_nullable_to_non_nullable
as int?,quota: freezed == quota ? _self.quota : quota // ignore: cast_nullable_to_non_nullable
as int?,deletedAt: freezed == deletedAt ? _self.deletedAt : deletedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}


/// @nodoc
mixin _$VoucherClaim {

 Voucher get voucher; DateTime get claimedAt;/// Kode booking yang sedang memakai voucher ini; null = belum dipakai.
 String? get bookingCode;
/// Create a copy of VoucherClaim
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$VoucherClaimCopyWith<VoucherClaim> get copyWith => _$VoucherClaimCopyWithImpl<VoucherClaim>(this as VoucherClaim, _$identity);

  /// Serializes this VoucherClaim to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as VoucherClaim;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is VoucherClaim&&(identical(other.voucher, _this.voucher) || other.voucher == _this.voucher)&&(identical(other.claimedAt, _this.claimedAt) || other.claimedAt == _this.claimedAt)&&(identical(other.bookingCode, _this.bookingCode) || other.bookingCode == _this.bookingCode));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as VoucherClaim;
  return Object.hash(runtimeType,_this.voucher,_this.claimedAt,_this.bookingCode);
}

@override
String toString() {
  final _this = this as VoucherClaim;
  return 'VoucherClaim(voucher: ${_this.voucher}, claimedAt: ${_this.claimedAt}, bookingCode: ${_this.bookingCode})';
}


}

/// @nodoc
abstract mixin class $VoucherClaimCopyWith<$Res>  {
  factory $VoucherClaimCopyWith(VoucherClaim value, $Res Function(VoucherClaim) _then) = _$VoucherClaimCopyWithImpl;
@useResult
$Res call({
 Voucher voucher, DateTime claimedAt, String? bookingCode
});


$VoucherCopyWith<$Res> get voucher;

}
/// @nodoc
class _$VoucherClaimCopyWithImpl<$Res>
    implements $VoucherClaimCopyWith<$Res> {
  _$VoucherClaimCopyWithImpl(this._self, this._then);

  final VoucherClaim _self;
  final $Res Function(VoucherClaim) _then;

/// Create a copy of VoucherClaim
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? voucher = null,Object? claimedAt = null,Object? bookingCode = freezed,}) {
  return _then(VoucherClaim(
voucher: null == voucher ? _self.voucher : voucher // ignore: cast_nullable_to_non_nullable
as Voucher,claimedAt: null == claimedAt ? _self.claimedAt : claimedAt // ignore: cast_nullable_to_non_nullable
as DateTime,bookingCode: freezed == bookingCode ? _self.bookingCode : bookingCode // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}
/// Create a copy of VoucherClaim
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$VoucherCopyWith<$Res> get voucher {
  
  return $VoucherCopyWith<$Res>(_self.voucher, (value) {
    return _then(_self.copyWith(voucher: value));
  });
}
}


/// Adds pattern-matching-related methods to [VoucherClaim].
extension VoucherClaimPatterns on VoucherClaim {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _VoucherClaim value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _VoucherClaim() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _VoucherClaim value)  $default,){
final _that = this;
switch (_that) {
case _VoucherClaim():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _VoucherClaim value)?  $default,){
final _that = this;
switch (_that) {
case _VoucherClaim() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( Voucher voucher,  DateTime claimedAt,  String? bookingCode)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _VoucherClaim() when $default != null:
return $default(_that.voucher,_that.claimedAt,_that.bookingCode);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( Voucher voucher,  DateTime claimedAt,  String? bookingCode)  $default,) {final _that = this;
switch (_that) {
case _VoucherClaim():
return $default(_that.voucher,_that.claimedAt,_that.bookingCode);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( Voucher voucher,  DateTime claimedAt,  String? bookingCode)?  $default,) {final _that = this;
switch (_that) {
case _VoucherClaim() when $default != null:
return $default(_that.voucher,_that.claimedAt,_that.bookingCode);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _VoucherClaim extends VoucherClaim {
  const _VoucherClaim({required this.voucher, required this.claimedAt, this.bookingCode}): super._();
  factory _VoucherClaim.fromJson(Map<String, dynamic> json) => _$VoucherClaimFromJson(json);

@override final  Voucher voucher;
@override final  DateTime claimedAt;
/// Kode booking yang sedang memakai voucher ini; null = belum dipakai.
@override final  String? bookingCode;

/// Create a copy of VoucherClaim
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$VoucherClaimCopyWith<_VoucherClaim> get copyWith => __$VoucherClaimCopyWithImpl<_VoucherClaim>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$VoucherClaimToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _VoucherClaim&&(identical(other.voucher, voucher) || other.voucher == voucher)&&(identical(other.claimedAt, claimedAt) || other.claimedAt == claimedAt)&&(identical(other.bookingCode, bookingCode) || other.bookingCode == bookingCode));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,voucher,claimedAt,bookingCode);
}

@override
String toString() {
    return 'VoucherClaim(voucher: $voucher, claimedAt: $claimedAt, bookingCode: $bookingCode)';
}


}

/// @nodoc
abstract mixin class _$VoucherClaimCopyWith<$Res> implements $VoucherClaimCopyWith<$Res> {
  factory _$VoucherClaimCopyWith(_VoucherClaim value, $Res Function(_VoucherClaim) _then) = __$VoucherClaimCopyWithImpl;
@override @useResult
$Res call({
 Voucher voucher, DateTime claimedAt, String? bookingCode
});


@override $VoucherCopyWith<$Res> get voucher;

}
/// @nodoc
class __$VoucherClaimCopyWithImpl<$Res>
    implements _$VoucherClaimCopyWith<$Res> {
  __$VoucherClaimCopyWithImpl(this._self, this._then);

  final _VoucherClaim _self;
  final $Res Function(_VoucherClaim) _then;

/// Create a copy of VoucherClaim
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? voucher = null,Object? claimedAt = null,Object? bookingCode = freezed,}) {
  return _then(_VoucherClaim(
voucher: null == voucher ? _self.voucher : voucher // ignore: cast_nullable_to_non_nullable
as Voucher,claimedAt: null == claimedAt ? _self.claimedAt : claimedAt // ignore: cast_nullable_to_non_nullable
as DateTime,bookingCode: freezed == bookingCode ? _self.bookingCode : bookingCode // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

/// Create a copy of VoucherClaim
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$VoucherCopyWith<$Res> get voucher {
  
  return $VoucherCopyWith<$Res>(_self.voucher, (value) {
    return _then(_self.copyWith(voucher: value));
  });
}
}

// dart format on
