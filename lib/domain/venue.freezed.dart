// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'venue.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$VenueContact {

 String get venueId; String get phone; String? get whatsapp;
/// Create a copy of VenueContact
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$VenueContactCopyWith<VenueContact> get copyWith => _$VenueContactCopyWithImpl<VenueContact>(this as VenueContact, _$identity);

  /// Serializes this VenueContact to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as VenueContact;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is VenueContact&&(identical(other.venueId, _this.venueId) || other.venueId == _this.venueId)&&(identical(other.phone, _this.phone) || other.phone == _this.phone)&&(identical(other.whatsapp, _this.whatsapp) || other.whatsapp == _this.whatsapp));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as VenueContact;
  return Object.hash(runtimeType,_this.venueId,_this.phone,_this.whatsapp);
}

@override
String toString() {
  final _this = this as VenueContact;
  return 'VenueContact(venueId: ${_this.venueId}, phone: ${_this.phone}, whatsapp: ${_this.whatsapp})';
}


}

/// @nodoc
abstract mixin class $VenueContactCopyWith<$Res>  {
  factory $VenueContactCopyWith(VenueContact value, $Res Function(VenueContact) _then) = _$VenueContactCopyWithImpl;
@useResult
$Res call({
 String venueId, String phone, String? whatsapp
});




}
/// @nodoc
class _$VenueContactCopyWithImpl<$Res>
    implements $VenueContactCopyWith<$Res> {
  _$VenueContactCopyWithImpl(this._self, this._then);

  final VenueContact _self;
  final $Res Function(VenueContact) _then;

/// Create a copy of VenueContact
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? venueId = null,Object? phone = null,Object? whatsapp = freezed,}) {
  return _then(VenueContact(
venueId: null == venueId ? _self.venueId : venueId // ignore: cast_nullable_to_non_nullable
as String,phone: null == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as String,whatsapp: freezed == whatsapp ? _self.whatsapp : whatsapp // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [VenueContact].
extension VenueContactPatterns on VenueContact {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _VenueContact value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _VenueContact() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _VenueContact value)  $default,){
final _that = this;
switch (_that) {
case _VenueContact():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _VenueContact value)?  $default,){
final _that = this;
switch (_that) {
case _VenueContact() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String venueId,  String phone,  String? whatsapp)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _VenueContact() when $default != null:
return $default(_that.venueId,_that.phone,_that.whatsapp);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String venueId,  String phone,  String? whatsapp)  $default,) {final _that = this;
switch (_that) {
case _VenueContact():
return $default(_that.venueId,_that.phone,_that.whatsapp);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String venueId,  String phone,  String? whatsapp)?  $default,) {final _that = this;
switch (_that) {
case _VenueContact() when $default != null:
return $default(_that.venueId,_that.phone,_that.whatsapp);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _VenueContact implements VenueContact {
  const _VenueContact({required this.venueId, required this.phone, this.whatsapp});
  factory _VenueContact.fromJson(Map<String, dynamic> json) => _$VenueContactFromJson(json);

@override final  String venueId;
@override final  String phone;
@override final  String? whatsapp;

/// Create a copy of VenueContact
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$VenueContactCopyWith<_VenueContact> get copyWith => __$VenueContactCopyWithImpl<_VenueContact>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$VenueContactToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _VenueContact&&(identical(other.venueId, venueId) || other.venueId == venueId)&&(identical(other.phone, phone) || other.phone == phone)&&(identical(other.whatsapp, whatsapp) || other.whatsapp == whatsapp));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,venueId,phone,whatsapp);
}

@override
String toString() {
    return 'VenueContact(venueId: $venueId, phone: $phone, whatsapp: $whatsapp)';
}


}

/// @nodoc
abstract mixin class _$VenueContactCopyWith<$Res> implements $VenueContactCopyWith<$Res> {
  factory _$VenueContactCopyWith(_VenueContact value, $Res Function(_VenueContact) _then) = __$VenueContactCopyWithImpl;
@override @useResult
$Res call({
 String venueId, String phone, String? whatsapp
});




}
/// @nodoc
class __$VenueContactCopyWithImpl<$Res>
    implements _$VenueContactCopyWith<$Res> {
  __$VenueContactCopyWithImpl(this._self, this._then);

  final _VenueContact _self;
  final $Res Function(_VenueContact) _then;

/// Create a copy of VenueContact
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? venueId = null,Object? phone = null,Object? whatsapp = freezed,}) {
  return _then(_VenueContact(
venueId: null == venueId ? _self.venueId : venueId // ignore: cast_nullable_to_non_nullable
as String,phone: null == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as String,whatsapp: freezed == whatsapp ? _self.whatsapp : whatsapp // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$Room {

 String get id; String get venueId; String get name; int get capacityMin; int get capacityMax; int get hourlyRate; int get minOrderPerPerson; int get maxDurationHours; List<Facility> get facilities; String? get photo; bool get isActive;/// Diarsipkan mitra: tersembunyi dari daftar, riwayat booking tetap utuh.
 DateTime? get archivedAt;
/// Create a copy of Room
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RoomCopyWith<Room> get copyWith => _$RoomCopyWithImpl<Room>(this as Room, _$identity);

  /// Serializes this Room to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as Room;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Room&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.venueId, _this.venueId) || other.venueId == _this.venueId)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.capacityMin, _this.capacityMin) || other.capacityMin == _this.capacityMin)&&(identical(other.capacityMax, _this.capacityMax) || other.capacityMax == _this.capacityMax)&&(identical(other.hourlyRate, _this.hourlyRate) || other.hourlyRate == _this.hourlyRate)&&(identical(other.minOrderPerPerson, _this.minOrderPerPerson) || other.minOrderPerPerson == _this.minOrderPerPerson)&&(identical(other.maxDurationHours, _this.maxDurationHours) || other.maxDurationHours == _this.maxDurationHours)&&const DeepCollectionEquality().equals(other.facilities, _this.facilities)&&(identical(other.photo, _this.photo) || other.photo == _this.photo)&&(identical(other.isActive, _this.isActive) || other.isActive == _this.isActive)&&(identical(other.archivedAt, _this.archivedAt) || other.archivedAt == _this.archivedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as Room;
  return Object.hash(runtimeType,_this.id,_this.venueId,_this.name,_this.capacityMin,_this.capacityMax,_this.hourlyRate,_this.minOrderPerPerson,_this.maxDurationHours,const DeepCollectionEquality().hash(_this.facilities),_this.photo,_this.isActive,_this.archivedAt);
}

@override
String toString() {
  final _this = this as Room;
  return 'Room(id: ${_this.id}, venueId: ${_this.venueId}, name: ${_this.name}, capacityMin: ${_this.capacityMin}, capacityMax: ${_this.capacityMax}, hourlyRate: ${_this.hourlyRate}, minOrderPerPerson: ${_this.minOrderPerPerson}, maxDurationHours: ${_this.maxDurationHours}, facilities: ${_this.facilities}, photo: ${_this.photo}, isActive: ${_this.isActive}, archivedAt: ${_this.archivedAt})';
}


}

/// @nodoc
abstract mixin class $RoomCopyWith<$Res>  {
  factory $RoomCopyWith(Room value, $Res Function(Room) _then) = _$RoomCopyWithImpl;
@useResult
$Res call({
 String id, String venueId, String name, int capacityMin, int capacityMax, int hourlyRate, int minOrderPerPerson, int maxDurationHours, List<Facility> facilities, String? photo, bool isActive, DateTime? archivedAt
});




}
/// @nodoc
class _$RoomCopyWithImpl<$Res>
    implements $RoomCopyWith<$Res> {
  _$RoomCopyWithImpl(this._self, this._then);

  final Room _self;
  final $Res Function(Room) _then;

/// Create a copy of Room
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? venueId = null,Object? name = null,Object? capacityMin = null,Object? capacityMax = null,Object? hourlyRate = null,Object? minOrderPerPerson = null,Object? maxDurationHours = null,Object? facilities = null,Object? photo = freezed,Object? isActive = null,Object? archivedAt = freezed,}) {
  return _then(Room(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,venueId: null == venueId ? _self.venueId : venueId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,capacityMin: null == capacityMin ? _self.capacityMin : capacityMin // ignore: cast_nullable_to_non_nullable
as int,capacityMax: null == capacityMax ? _self.capacityMax : capacityMax // ignore: cast_nullable_to_non_nullable
as int,hourlyRate: null == hourlyRate ? _self.hourlyRate : hourlyRate // ignore: cast_nullable_to_non_nullable
as int,minOrderPerPerson: null == minOrderPerPerson ? _self.minOrderPerPerson : minOrderPerPerson // ignore: cast_nullable_to_non_nullable
as int,maxDurationHours: null == maxDurationHours ? _self.maxDurationHours : maxDurationHours // ignore: cast_nullable_to_non_nullable
as int,facilities: null == facilities ? _self.facilities : facilities // ignore: cast_nullable_to_non_nullable
as List<Facility>,photo: freezed == photo ? _self.photo : photo // ignore: cast_nullable_to_non_nullable
as String?,isActive: null == isActive ? _self.isActive : isActive // ignore: cast_nullable_to_non_nullable
as bool,archivedAt: freezed == archivedAt ? _self.archivedAt : archivedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [Room].
extension RoomPatterns on Room {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Room value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Room() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Room value)  $default,){
final _that = this;
switch (_that) {
case _Room():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Room value)?  $default,){
final _that = this;
switch (_that) {
case _Room() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String venueId,  String name,  int capacityMin,  int capacityMax,  int hourlyRate,  int minOrderPerPerson,  int maxDurationHours,  List<Facility> facilities,  String? photo,  bool isActive,  DateTime? archivedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Room() when $default != null:
return $default(_that.id,_that.venueId,_that.name,_that.capacityMin,_that.capacityMax,_that.hourlyRate,_that.minOrderPerPerson,_that.maxDurationHours,_that.facilities,_that.photo,_that.isActive,_that.archivedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String venueId,  String name,  int capacityMin,  int capacityMax,  int hourlyRate,  int minOrderPerPerson,  int maxDurationHours,  List<Facility> facilities,  String? photo,  bool isActive,  DateTime? archivedAt)  $default,) {final _that = this;
switch (_that) {
case _Room():
return $default(_that.id,_that.venueId,_that.name,_that.capacityMin,_that.capacityMax,_that.hourlyRate,_that.minOrderPerPerson,_that.maxDurationHours,_that.facilities,_that.photo,_that.isActive,_that.archivedAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String venueId,  String name,  int capacityMin,  int capacityMax,  int hourlyRate,  int minOrderPerPerson,  int maxDurationHours,  List<Facility> facilities,  String? photo,  bool isActive,  DateTime? archivedAt)?  $default,) {final _that = this;
switch (_that) {
case _Room() when $default != null:
return $default(_that.id,_that.venueId,_that.name,_that.capacityMin,_that.capacityMax,_that.hourlyRate,_that.minOrderPerPerson,_that.maxDurationHours,_that.facilities,_that.photo,_that.isActive,_that.archivedAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Room extends Room {
  const _Room({required this.id, required this.venueId, required this.name, required this.capacityMin, required this.capacityMax, this.hourlyRate = 0, this.minOrderPerPerson = 0, this.maxDurationHours = 3,  List<Facility> facilities = const [], this.photo, this.isActive = true, this.archivedAt}): _facilities = facilities,super._();
  factory _Room.fromJson(Map<String, dynamic> json) => _$RoomFromJson(json);

@override final  String id;
@override final  String venueId;
@override final  String name;
@override final  int capacityMin;
@override final  int capacityMax;
@override@JsonKey() final  int hourlyRate;
@override@JsonKey() final  int minOrderPerPerson;
@override@JsonKey() final  int maxDurationHours;
 final  List<Facility> _facilities;
@override@JsonKey() List<Facility> get facilities {
  if (_facilities is EqualUnmodifiableListView) return _facilities;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_facilities);
}

@override final  String? photo;
@override@JsonKey() final  bool isActive;
/// Diarsipkan mitra: tersembunyi dari daftar, riwayat booking tetap utuh.
@override final  DateTime? archivedAt;

/// Create a copy of Room
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RoomCopyWith<_Room> get copyWith => __$RoomCopyWithImpl<_Room>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$RoomToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Room&&(identical(other.id, id) || other.id == id)&&(identical(other.venueId, venueId) || other.venueId == venueId)&&(identical(other.name, name) || other.name == name)&&(identical(other.capacityMin, capacityMin) || other.capacityMin == capacityMin)&&(identical(other.capacityMax, capacityMax) || other.capacityMax == capacityMax)&&(identical(other.hourlyRate, hourlyRate) || other.hourlyRate == hourlyRate)&&(identical(other.minOrderPerPerson, minOrderPerPerson) || other.minOrderPerPerson == minOrderPerPerson)&&(identical(other.maxDurationHours, maxDurationHours) || other.maxDurationHours == maxDurationHours)&&const DeepCollectionEquality().equals(other.facilities, _facilities)&&(identical(other.photo, photo) || other.photo == photo)&&(identical(other.isActive, isActive) || other.isActive == isActive)&&(identical(other.archivedAt, archivedAt) || other.archivedAt == archivedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,venueId,name,capacityMin,capacityMax,hourlyRate,minOrderPerPerson,maxDurationHours,const DeepCollectionEquality().hash(_facilities),photo,isActive,archivedAt);
}

@override
String toString() {
    return 'Room(id: $id, venueId: $venueId, name: $name, capacityMin: $capacityMin, capacityMax: $capacityMax, hourlyRate: $hourlyRate, minOrderPerPerson: $minOrderPerPerson, maxDurationHours: $maxDurationHours, facilities: $facilities, photo: $photo, isActive: $isActive, archivedAt: $archivedAt)';
}


}

/// @nodoc
abstract mixin class _$RoomCopyWith<$Res> implements $RoomCopyWith<$Res> {
  factory _$RoomCopyWith(_Room value, $Res Function(_Room) _then) = __$RoomCopyWithImpl;
@override @useResult
$Res call({
 String id, String venueId, String name, int capacityMin, int capacityMax, int hourlyRate, int minOrderPerPerson, int maxDurationHours, List<Facility> facilities, String? photo, bool isActive, DateTime? archivedAt
});




}
/// @nodoc
class __$RoomCopyWithImpl<$Res>
    implements _$RoomCopyWith<$Res> {
  __$RoomCopyWithImpl(this._self, this._then);

  final _Room _self;
  final $Res Function(_Room) _then;

/// Create a copy of Room
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? venueId = null,Object? name = null,Object? capacityMin = null,Object? capacityMax = null,Object? hourlyRate = null,Object? minOrderPerPerson = null,Object? maxDurationHours = null,Object? facilities = null,Object? photo = freezed,Object? isActive = null,Object? archivedAt = freezed,}) {
  return _then(_Room(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,venueId: null == venueId ? _self.venueId : venueId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,capacityMin: null == capacityMin ? _self.capacityMin : capacityMin // ignore: cast_nullable_to_non_nullable
as int,capacityMax: null == capacityMax ? _self.capacityMax : capacityMax // ignore: cast_nullable_to_non_nullable
as int,hourlyRate: null == hourlyRate ? _self.hourlyRate : hourlyRate // ignore: cast_nullable_to_non_nullable
as int,minOrderPerPerson: null == minOrderPerPerson ? _self.minOrderPerPerson : minOrderPerPerson // ignore: cast_nullable_to_non_nullable
as int,maxDurationHours: null == maxDurationHours ? _self.maxDurationHours : maxDurationHours // ignore: cast_nullable_to_non_nullable
as int,facilities: null == facilities ? _self._facilities : facilities // ignore: cast_nullable_to_non_nullable
as List<Facility>,photo: freezed == photo ? _self.photo : photo // ignore: cast_nullable_to_non_nullable
as String?,isActive: null == isActive ? _self.isActive : isActive // ignore: cast_nullable_to_non_nullable
as bool,archivedAt: freezed == archivedAt ? _self.archivedAt : archivedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}


/// @nodoc
mixin _$MenuItem {

 String get id; String get venueId; String get name; int get price; String? get description; String? get photo;
/// Create a copy of MenuItem
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MenuItemCopyWith<MenuItem> get copyWith => _$MenuItemCopyWithImpl<MenuItem>(this as MenuItem, _$identity);

  /// Serializes this MenuItem to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as MenuItem;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MenuItem&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.venueId, _this.venueId) || other.venueId == _this.venueId)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.price, _this.price) || other.price == _this.price)&&(identical(other.description, _this.description) || other.description == _this.description)&&(identical(other.photo, _this.photo) || other.photo == _this.photo));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as MenuItem;
  return Object.hash(runtimeType,_this.id,_this.venueId,_this.name,_this.price,_this.description,_this.photo);
}

@override
String toString() {
  final _this = this as MenuItem;
  return 'MenuItem(id: ${_this.id}, venueId: ${_this.venueId}, name: ${_this.name}, price: ${_this.price}, description: ${_this.description}, photo: ${_this.photo})';
}


}

/// @nodoc
abstract mixin class $MenuItemCopyWith<$Res>  {
  factory $MenuItemCopyWith(MenuItem value, $Res Function(MenuItem) _then) = _$MenuItemCopyWithImpl;
@useResult
$Res call({
 String id, String venueId, String name, int price, String? description, String? photo
});




}
/// @nodoc
class _$MenuItemCopyWithImpl<$Res>
    implements $MenuItemCopyWith<$Res> {
  _$MenuItemCopyWithImpl(this._self, this._then);

  final MenuItem _self;
  final $Res Function(MenuItem) _then;

/// Create a copy of MenuItem
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? venueId = null,Object? name = null,Object? price = null,Object? description = freezed,Object? photo = freezed,}) {
  return _then(MenuItem(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,venueId: null == venueId ? _self.venueId : venueId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,price: null == price ? _self.price : price // ignore: cast_nullable_to_non_nullable
as int,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,photo: freezed == photo ? _self.photo : photo // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [MenuItem].
extension MenuItemPatterns on MenuItem {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _MenuItem value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _MenuItem() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _MenuItem value)  $default,){
final _that = this;
switch (_that) {
case _MenuItem():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _MenuItem value)?  $default,){
final _that = this;
switch (_that) {
case _MenuItem() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String venueId,  String name,  int price,  String? description,  String? photo)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _MenuItem() when $default != null:
return $default(_that.id,_that.venueId,_that.name,_that.price,_that.description,_that.photo);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String venueId,  String name,  int price,  String? description,  String? photo)  $default,) {final _that = this;
switch (_that) {
case _MenuItem():
return $default(_that.id,_that.venueId,_that.name,_that.price,_that.description,_that.photo);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String venueId,  String name,  int price,  String? description,  String? photo)?  $default,) {final _that = this;
switch (_that) {
case _MenuItem() when $default != null:
return $default(_that.id,_that.venueId,_that.name,_that.price,_that.description,_that.photo);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _MenuItem implements MenuItem {
  const _MenuItem({required this.id, required this.venueId, required this.name, required this.price, this.description, this.photo});
  factory _MenuItem.fromJson(Map<String, dynamic> json) => _$MenuItemFromJson(json);

@override final  String id;
@override final  String venueId;
@override final  String name;
@override final  int price;
@override final  String? description;
@override final  String? photo;

/// Create a copy of MenuItem
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MenuItemCopyWith<_MenuItem> get copyWith => __$MenuItemCopyWithImpl<_MenuItem>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$MenuItemToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _MenuItem&&(identical(other.id, id) || other.id == id)&&(identical(other.venueId, venueId) || other.venueId == venueId)&&(identical(other.name, name) || other.name == name)&&(identical(other.price, price) || other.price == price)&&(identical(other.description, description) || other.description == description)&&(identical(other.photo, photo) || other.photo == photo));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,venueId,name,price,description,photo);
}

@override
String toString() {
    return 'MenuItem(id: $id, venueId: $venueId, name: $name, price: $price, description: $description, photo: $photo)';
}


}

/// @nodoc
abstract mixin class _$MenuItemCopyWith<$Res> implements $MenuItemCopyWith<$Res> {
  factory _$MenuItemCopyWith(_MenuItem value, $Res Function(_MenuItem) _then) = __$MenuItemCopyWithImpl;
@override @useResult
$Res call({
 String id, String venueId, String name, int price, String? description, String? photo
});




}
/// @nodoc
class __$MenuItemCopyWithImpl<$Res>
    implements _$MenuItemCopyWith<$Res> {
  __$MenuItemCopyWithImpl(this._self, this._then);

  final _MenuItem _self;
  final $Res Function(_MenuItem) _then;

/// Create a copy of MenuItem
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? venueId = null,Object? name = null,Object? price = null,Object? description = freezed,Object? photo = freezed,}) {
  return _then(_MenuItem(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,venueId: null == venueId ? _self.venueId : venueId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,price: null == price ? _self.price : price // ignore: cast_nullable_to_non_nullable
as int,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,photo: freezed == photo ? _self.photo : photo // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$Promo {

 String get id; String get venueId; String get name; int get startMinute; int get endMinute; List<int> get weekdays; int get percent; int? get minGuests; List<String> get roomIds; bool get isActive; DateTime? get archivedAt;
/// Create a copy of Promo
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PromoCopyWith<Promo> get copyWith => _$PromoCopyWithImpl<Promo>(this as Promo, _$identity);

  /// Serializes this Promo to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as Promo;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Promo&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.venueId, _this.venueId) || other.venueId == _this.venueId)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.startMinute, _this.startMinute) || other.startMinute == _this.startMinute)&&(identical(other.endMinute, _this.endMinute) || other.endMinute == _this.endMinute)&&const DeepCollectionEquality().equals(other.weekdays, _this.weekdays)&&(identical(other.percent, _this.percent) || other.percent == _this.percent)&&(identical(other.minGuests, _this.minGuests) || other.minGuests == _this.minGuests)&&const DeepCollectionEquality().equals(other.roomIds, _this.roomIds)&&(identical(other.isActive, _this.isActive) || other.isActive == _this.isActive)&&(identical(other.archivedAt, _this.archivedAt) || other.archivedAt == _this.archivedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as Promo;
  return Object.hash(runtimeType,_this.id,_this.venueId,_this.name,_this.startMinute,_this.endMinute,const DeepCollectionEquality().hash(_this.weekdays),_this.percent,_this.minGuests,const DeepCollectionEquality().hash(_this.roomIds),_this.isActive,_this.archivedAt);
}

@override
String toString() {
  final _this = this as Promo;
  return 'Promo(id: ${_this.id}, venueId: ${_this.venueId}, name: ${_this.name}, startMinute: ${_this.startMinute}, endMinute: ${_this.endMinute}, weekdays: ${_this.weekdays}, percent: ${_this.percent}, minGuests: ${_this.minGuests}, roomIds: ${_this.roomIds}, isActive: ${_this.isActive}, archivedAt: ${_this.archivedAt})';
}


}

/// @nodoc
abstract mixin class $PromoCopyWith<$Res>  {
  factory $PromoCopyWith(Promo value, $Res Function(Promo) _then) = _$PromoCopyWithImpl;
@useResult
$Res call({
 String id, String venueId, String name, int startMinute, int endMinute, List<int> weekdays, int percent, int? minGuests, List<String> roomIds, bool isActive, DateTime? archivedAt
});




}
/// @nodoc
class _$PromoCopyWithImpl<$Res>
    implements $PromoCopyWith<$Res> {
  _$PromoCopyWithImpl(this._self, this._then);

  final Promo _self;
  final $Res Function(Promo) _then;

/// Create a copy of Promo
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? venueId = null,Object? name = null,Object? startMinute = null,Object? endMinute = null,Object? weekdays = null,Object? percent = null,Object? minGuests = freezed,Object? roomIds = null,Object? isActive = null,Object? archivedAt = freezed,}) {
  return _then(Promo(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,venueId: null == venueId ? _self.venueId : venueId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,startMinute: null == startMinute ? _self.startMinute : startMinute // ignore: cast_nullable_to_non_nullable
as int,endMinute: null == endMinute ? _self.endMinute : endMinute // ignore: cast_nullable_to_non_nullable
as int,weekdays: null == weekdays ? _self.weekdays : weekdays // ignore: cast_nullable_to_non_nullable
as List<int>,percent: null == percent ? _self.percent : percent // ignore: cast_nullable_to_non_nullable
as int,minGuests: freezed == minGuests ? _self.minGuests : minGuests // ignore: cast_nullable_to_non_nullable
as int?,roomIds: null == roomIds ? _self.roomIds : roomIds // ignore: cast_nullable_to_non_nullable
as List<String>,isActive: null == isActive ? _self.isActive : isActive // ignore: cast_nullable_to_non_nullable
as bool,archivedAt: freezed == archivedAt ? _self.archivedAt : archivedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [Promo].
extension PromoPatterns on Promo {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Promo value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Promo() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Promo value)  $default,){
final _that = this;
switch (_that) {
case _Promo():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Promo value)?  $default,){
final _that = this;
switch (_that) {
case _Promo() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String venueId,  String name,  int startMinute,  int endMinute,  List<int> weekdays,  int percent,  int? minGuests,  List<String> roomIds,  bool isActive,  DateTime? archivedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Promo() when $default != null:
return $default(_that.id,_that.venueId,_that.name,_that.startMinute,_that.endMinute,_that.weekdays,_that.percent,_that.minGuests,_that.roomIds,_that.isActive,_that.archivedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String venueId,  String name,  int startMinute,  int endMinute,  List<int> weekdays,  int percent,  int? minGuests,  List<String> roomIds,  bool isActive,  DateTime? archivedAt)  $default,) {final _that = this;
switch (_that) {
case _Promo():
return $default(_that.id,_that.venueId,_that.name,_that.startMinute,_that.endMinute,_that.weekdays,_that.percent,_that.minGuests,_that.roomIds,_that.isActive,_that.archivedAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String venueId,  String name,  int startMinute,  int endMinute,  List<int> weekdays,  int percent,  int? minGuests,  List<String> roomIds,  bool isActive,  DateTime? archivedAt)?  $default,) {final _that = this;
switch (_that) {
case _Promo() when $default != null:
return $default(_that.id,_that.venueId,_that.name,_that.startMinute,_that.endMinute,_that.weekdays,_that.percent,_that.minGuests,_that.roomIds,_that.isActive,_that.archivedAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Promo extends Promo {
  const _Promo({required this.id, required this.venueId, required this.name, required this.startMinute, required this.endMinute, required  List<int> weekdays, required this.percent, this.minGuests,  List<String> roomIds = const [], this.isActive = true, this.archivedAt}): _weekdays = weekdays,_roomIds = roomIds,super._();
  factory _Promo.fromJson(Map<String, dynamic> json) => _$PromoFromJson(json);

@override final  String id;
@override final  String venueId;
@override final  String name;
@override final  int startMinute;
@override final  int endMinute;
 final  List<int> _weekdays;
@override List<int> get weekdays {
  if (_weekdays is EqualUnmodifiableListView) return _weekdays;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_weekdays);
}

@override final  int percent;
@override final  int? minGuests;
 final  List<String> _roomIds;
@override@JsonKey() List<String> get roomIds {
  if (_roomIds is EqualUnmodifiableListView) return _roomIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_roomIds);
}

@override@JsonKey() final  bool isActive;
@override final  DateTime? archivedAt;

/// Create a copy of Promo
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PromoCopyWith<_Promo> get copyWith => __$PromoCopyWithImpl<_Promo>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PromoToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Promo&&(identical(other.id, id) || other.id == id)&&(identical(other.venueId, venueId) || other.venueId == venueId)&&(identical(other.name, name) || other.name == name)&&(identical(other.startMinute, startMinute) || other.startMinute == startMinute)&&(identical(other.endMinute, endMinute) || other.endMinute == endMinute)&&const DeepCollectionEquality().equals(other.weekdays, _weekdays)&&(identical(other.percent, percent) || other.percent == percent)&&(identical(other.minGuests, minGuests) || other.minGuests == minGuests)&&const DeepCollectionEquality().equals(other.roomIds, _roomIds)&&(identical(other.isActive, isActive) || other.isActive == isActive)&&(identical(other.archivedAt, archivedAt) || other.archivedAt == archivedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,venueId,name,startMinute,endMinute,const DeepCollectionEquality().hash(_weekdays),percent,minGuests,const DeepCollectionEquality().hash(_roomIds),isActive,archivedAt);
}

@override
String toString() {
    return 'Promo(id: $id, venueId: $venueId, name: $name, startMinute: $startMinute, endMinute: $endMinute, weekdays: $weekdays, percent: $percent, minGuests: $minGuests, roomIds: $roomIds, isActive: $isActive, archivedAt: $archivedAt)';
}


}

/// @nodoc
abstract mixin class _$PromoCopyWith<$Res> implements $PromoCopyWith<$Res> {
  factory _$PromoCopyWith(_Promo value, $Res Function(_Promo) _then) = __$PromoCopyWithImpl;
@override @useResult
$Res call({
 String id, String venueId, String name, int startMinute, int endMinute, List<int> weekdays, int percent, int? minGuests, List<String> roomIds, bool isActive, DateTime? archivedAt
});




}
/// @nodoc
class __$PromoCopyWithImpl<$Res>
    implements _$PromoCopyWith<$Res> {
  __$PromoCopyWithImpl(this._self, this._then);

  final _Promo _self;
  final $Res Function(_Promo) _then;

/// Create a copy of Promo
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? venueId = null,Object? name = null,Object? startMinute = null,Object? endMinute = null,Object? weekdays = null,Object? percent = null,Object? minGuests = freezed,Object? roomIds = null,Object? isActive = null,Object? archivedAt = freezed,}) {
  return _then(_Promo(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,venueId: null == venueId ? _self.venueId : venueId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,startMinute: null == startMinute ? _self.startMinute : startMinute // ignore: cast_nullable_to_non_nullable
as int,endMinute: null == endMinute ? _self.endMinute : endMinute // ignore: cast_nullable_to_non_nullable
as int,weekdays: null == weekdays ? _self._weekdays : weekdays // ignore: cast_nullable_to_non_nullable
as List<int>,percent: null == percent ? _self.percent : percent // ignore: cast_nullable_to_non_nullable
as int,minGuests: freezed == minGuests ? _self.minGuests : minGuests // ignore: cast_nullable_to_non_nullable
as int?,roomIds: null == roomIds ? _self._roomIds : roomIds // ignore: cast_nullable_to_non_nullable
as List<String>,isActive: null == isActive ? _self.isActive : isActive // ignore: cast_nullable_to_non_nullable
as bool,archivedAt: freezed == archivedAt ? _self.archivedAt : archivedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}


/// @nodoc
mixin _$SlotBlock {

 String get id; String get roomId; DateTime get startsAt; DateTime get endsAt; String? get reason; bool get weeklyRepeat;
/// Create a copy of SlotBlock
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SlotBlockCopyWith<SlotBlock> get copyWith => _$SlotBlockCopyWithImpl<SlotBlock>(this as SlotBlock, _$identity);

  /// Serializes this SlotBlock to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SlotBlock;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SlotBlock&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.roomId, _this.roomId) || other.roomId == _this.roomId)&&(identical(other.startsAt, _this.startsAt) || other.startsAt == _this.startsAt)&&(identical(other.endsAt, _this.endsAt) || other.endsAt == _this.endsAt)&&(identical(other.reason, _this.reason) || other.reason == _this.reason)&&(identical(other.weeklyRepeat, _this.weeklyRepeat) || other.weeklyRepeat == _this.weeklyRepeat));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SlotBlock;
  return Object.hash(runtimeType,_this.id,_this.roomId,_this.startsAt,_this.endsAt,_this.reason,_this.weeklyRepeat);
}

@override
String toString() {
  final _this = this as SlotBlock;
  return 'SlotBlock(id: ${_this.id}, roomId: ${_this.roomId}, startsAt: ${_this.startsAt}, endsAt: ${_this.endsAt}, reason: ${_this.reason}, weeklyRepeat: ${_this.weeklyRepeat})';
}


}

/// @nodoc
abstract mixin class $SlotBlockCopyWith<$Res>  {
  factory $SlotBlockCopyWith(SlotBlock value, $Res Function(SlotBlock) _then) = _$SlotBlockCopyWithImpl;
@useResult
$Res call({
 String id, String roomId, DateTime startsAt, DateTime endsAt, String? reason, bool weeklyRepeat
});




}
/// @nodoc
class _$SlotBlockCopyWithImpl<$Res>
    implements $SlotBlockCopyWith<$Res> {
  _$SlotBlockCopyWithImpl(this._self, this._then);

  final SlotBlock _self;
  final $Res Function(SlotBlock) _then;

/// Create a copy of SlotBlock
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? roomId = null,Object? startsAt = null,Object? endsAt = null,Object? reason = freezed,Object? weeklyRepeat = null,}) {
  return _then(SlotBlock(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,roomId: null == roomId ? _self.roomId : roomId // ignore: cast_nullable_to_non_nullable
as String,startsAt: null == startsAt ? _self.startsAt : startsAt // ignore: cast_nullable_to_non_nullable
as DateTime,endsAt: null == endsAt ? _self.endsAt : endsAt // ignore: cast_nullable_to_non_nullable
as DateTime,reason: freezed == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as String?,weeklyRepeat: null == weeklyRepeat ? _self.weeklyRepeat : weeklyRepeat // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [SlotBlock].
extension SlotBlockPatterns on SlotBlock {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SlotBlock value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SlotBlock() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SlotBlock value)  $default,){
final _that = this;
switch (_that) {
case _SlotBlock():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SlotBlock value)?  $default,){
final _that = this;
switch (_that) {
case _SlotBlock() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String roomId,  DateTime startsAt,  DateTime endsAt,  String? reason,  bool weeklyRepeat)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SlotBlock() when $default != null:
return $default(_that.id,_that.roomId,_that.startsAt,_that.endsAt,_that.reason,_that.weeklyRepeat);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String roomId,  DateTime startsAt,  DateTime endsAt,  String? reason,  bool weeklyRepeat)  $default,) {final _that = this;
switch (_that) {
case _SlotBlock():
return $default(_that.id,_that.roomId,_that.startsAt,_that.endsAt,_that.reason,_that.weeklyRepeat);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String roomId,  DateTime startsAt,  DateTime endsAt,  String? reason,  bool weeklyRepeat)?  $default,) {final _that = this;
switch (_that) {
case _SlotBlock() when $default != null:
return $default(_that.id,_that.roomId,_that.startsAt,_that.endsAt,_that.reason,_that.weeklyRepeat);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _SlotBlock implements SlotBlock {
  const _SlotBlock({required this.id, required this.roomId, required this.startsAt, required this.endsAt, this.reason, this.weeklyRepeat = false});
  factory _SlotBlock.fromJson(Map<String, dynamic> json) => _$SlotBlockFromJson(json);

@override final  String id;
@override final  String roomId;
@override final  DateTime startsAt;
@override final  DateTime endsAt;
@override final  String? reason;
@override@JsonKey() final  bool weeklyRepeat;

/// Create a copy of SlotBlock
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SlotBlockCopyWith<_SlotBlock> get copyWith => __$SlotBlockCopyWithImpl<_SlotBlock>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SlotBlockToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SlotBlock&&(identical(other.id, id) || other.id == id)&&(identical(other.roomId, roomId) || other.roomId == roomId)&&(identical(other.startsAt, startsAt) || other.startsAt == startsAt)&&(identical(other.endsAt, endsAt) || other.endsAt == endsAt)&&(identical(other.reason, reason) || other.reason == reason)&&(identical(other.weeklyRepeat, weeklyRepeat) || other.weeklyRepeat == weeklyRepeat));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,roomId,startsAt,endsAt,reason,weeklyRepeat);
}

@override
String toString() {
    return 'SlotBlock(id: $id, roomId: $roomId, startsAt: $startsAt, endsAt: $endsAt, reason: $reason, weeklyRepeat: $weeklyRepeat)';
}


}

/// @nodoc
abstract mixin class _$SlotBlockCopyWith<$Res> implements $SlotBlockCopyWith<$Res> {
  factory _$SlotBlockCopyWith(_SlotBlock value, $Res Function(_SlotBlock) _then) = __$SlotBlockCopyWithImpl;
@override @useResult
$Res call({
 String id, String roomId, DateTime startsAt, DateTime endsAt, String? reason, bool weeklyRepeat
});




}
/// @nodoc
class __$SlotBlockCopyWithImpl<$Res>
    implements _$SlotBlockCopyWith<$Res> {
  __$SlotBlockCopyWithImpl(this._self, this._then);

  final _SlotBlock _self;
  final $Res Function(_SlotBlock) _then;

/// Create a copy of SlotBlock
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? roomId = null,Object? startsAt = null,Object? endsAt = null,Object? reason = freezed,Object? weeklyRepeat = null,}) {
  return _then(_SlotBlock(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,roomId: null == roomId ? _self.roomId : roomId // ignore: cast_nullable_to_non_nullable
as String,startsAt: null == startsAt ? _self.startsAt : startsAt // ignore: cast_nullable_to_non_nullable
as DateTime,endsAt: null == endsAt ? _self.endsAt : endsAt // ignore: cast_nullable_to_non_nullable
as DateTime,reason: freezed == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as String?,weeklyRepeat: null == weeklyRepeat ? _self.weeklyRepeat : weeklyRepeat // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}


/// @nodoc
mixin _$Venue {

 String get id; String get partnerId; String get name; String get area; String get address; int get openMinute; int get closeMinute; List<int> get closedWeekdays; String? get description; List<String> get photos; List<Facility> get facilities; String? get houseRules; bool get priceIncludesTax; VerificationStatus get verification; String? get verificationNote; String? get verifiedBy; DateTime? get verifiedAt; double get rating; int get ratingCount; DateTime? get createdAt;/// Ditutup mitra / disuspend admin: hilang dari pencarian penyewa.
 DateTime? get archivedAt;/// Siapa yang menutup (mitra pemilik atau admin) dan alasannya (suspend).
 String? get archivedBy; String? get archiveReason; List<Room> get rooms; List<MenuItem> get menu; List<Promo> get promos;
/// Create a copy of Venue
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$VenueCopyWith<Venue> get copyWith => _$VenueCopyWithImpl<Venue>(this as Venue, _$identity);

  /// Serializes this Venue to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as Venue;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Venue&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.partnerId, _this.partnerId) || other.partnerId == _this.partnerId)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.area, _this.area) || other.area == _this.area)&&(identical(other.address, _this.address) || other.address == _this.address)&&(identical(other.openMinute, _this.openMinute) || other.openMinute == _this.openMinute)&&(identical(other.closeMinute, _this.closeMinute) || other.closeMinute == _this.closeMinute)&&const DeepCollectionEquality().equals(other.closedWeekdays, _this.closedWeekdays)&&(identical(other.description, _this.description) || other.description == _this.description)&&const DeepCollectionEquality().equals(other.photos, _this.photos)&&const DeepCollectionEquality().equals(other.facilities, _this.facilities)&&(identical(other.houseRules, _this.houseRules) || other.houseRules == _this.houseRules)&&(identical(other.priceIncludesTax, _this.priceIncludesTax) || other.priceIncludesTax == _this.priceIncludesTax)&&(identical(other.verification, _this.verification) || other.verification == _this.verification)&&(identical(other.verificationNote, _this.verificationNote) || other.verificationNote == _this.verificationNote)&&(identical(other.verifiedBy, _this.verifiedBy) || other.verifiedBy == _this.verifiedBy)&&(identical(other.verifiedAt, _this.verifiedAt) || other.verifiedAt == _this.verifiedAt)&&(identical(other.rating, _this.rating) || other.rating == _this.rating)&&(identical(other.ratingCount, _this.ratingCount) || other.ratingCount == _this.ratingCount)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.archivedAt, _this.archivedAt) || other.archivedAt == _this.archivedAt)&&(identical(other.archivedBy, _this.archivedBy) || other.archivedBy == _this.archivedBy)&&(identical(other.archiveReason, _this.archiveReason) || other.archiveReason == _this.archiveReason)&&const DeepCollectionEquality().equals(other.rooms, _this.rooms)&&const DeepCollectionEquality().equals(other.menu, _this.menu)&&const DeepCollectionEquality().equals(other.promos, _this.promos));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as Venue;
  return Object.hashAll([runtimeType,_this.id,_this.partnerId,_this.name,_this.area,_this.address,_this.openMinute,_this.closeMinute,const DeepCollectionEquality().hash(_this.closedWeekdays),_this.description,const DeepCollectionEquality().hash(_this.photos),const DeepCollectionEquality().hash(_this.facilities),_this.houseRules,_this.priceIncludesTax,_this.verification,_this.verificationNote,_this.verifiedBy,_this.verifiedAt,_this.rating,_this.ratingCount,_this.createdAt,_this.archivedAt,_this.archivedBy,_this.archiveReason,const DeepCollectionEquality().hash(_this.rooms),const DeepCollectionEquality().hash(_this.menu),const DeepCollectionEquality().hash(_this.promos)]);
}

@override
String toString() {
  final _this = this as Venue;
  return 'Venue(id: ${_this.id}, partnerId: ${_this.partnerId}, name: ${_this.name}, area: ${_this.area}, address: ${_this.address}, openMinute: ${_this.openMinute}, closeMinute: ${_this.closeMinute}, closedWeekdays: ${_this.closedWeekdays}, description: ${_this.description}, photos: ${_this.photos}, facilities: ${_this.facilities}, houseRules: ${_this.houseRules}, priceIncludesTax: ${_this.priceIncludesTax}, verification: ${_this.verification}, verificationNote: ${_this.verificationNote}, verifiedBy: ${_this.verifiedBy}, verifiedAt: ${_this.verifiedAt}, rating: ${_this.rating}, ratingCount: ${_this.ratingCount}, createdAt: ${_this.createdAt}, archivedAt: ${_this.archivedAt}, archivedBy: ${_this.archivedBy}, archiveReason: ${_this.archiveReason}, rooms: ${_this.rooms}, menu: ${_this.menu}, promos: ${_this.promos})';
}


}

/// @nodoc
abstract mixin class $VenueCopyWith<$Res>  {
  factory $VenueCopyWith(Venue value, $Res Function(Venue) _then) = _$VenueCopyWithImpl;
@useResult
$Res call({
 String id, String partnerId, String name, String area, String address, int openMinute, int closeMinute, List<int> closedWeekdays, String? description, List<String> photos, List<Facility> facilities, String? houseRules, bool priceIncludesTax, VerificationStatus verification, String? verificationNote, String? verifiedBy, DateTime? verifiedAt, double rating, int ratingCount, DateTime? createdAt, DateTime? archivedAt, String? archivedBy, String? archiveReason, List<Room> rooms, List<MenuItem> menu, List<Promo> promos
});




}
/// @nodoc
class _$VenueCopyWithImpl<$Res>
    implements $VenueCopyWith<$Res> {
  _$VenueCopyWithImpl(this._self, this._then);

  final Venue _self;
  final $Res Function(Venue) _then;

/// Create a copy of Venue
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? partnerId = null,Object? name = null,Object? area = null,Object? address = null,Object? openMinute = null,Object? closeMinute = null,Object? closedWeekdays = null,Object? description = freezed,Object? photos = null,Object? facilities = null,Object? houseRules = freezed,Object? priceIncludesTax = null,Object? verification = null,Object? verificationNote = freezed,Object? verifiedBy = freezed,Object? verifiedAt = freezed,Object? rating = null,Object? ratingCount = null,Object? createdAt = freezed,Object? archivedAt = freezed,Object? archivedBy = freezed,Object? archiveReason = freezed,Object? rooms = null,Object? menu = null,Object? promos = null,}) {
  return _then(Venue(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,partnerId: null == partnerId ? _self.partnerId : partnerId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,area: null == area ? _self.area : area // ignore: cast_nullable_to_non_nullable
as String,address: null == address ? _self.address : address // ignore: cast_nullable_to_non_nullable
as String,openMinute: null == openMinute ? _self.openMinute : openMinute // ignore: cast_nullable_to_non_nullable
as int,closeMinute: null == closeMinute ? _self.closeMinute : closeMinute // ignore: cast_nullable_to_non_nullable
as int,closedWeekdays: null == closedWeekdays ? _self.closedWeekdays : closedWeekdays // ignore: cast_nullable_to_non_nullable
as List<int>,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,photos: null == photos ? _self.photos : photos // ignore: cast_nullable_to_non_nullable
as List<String>,facilities: null == facilities ? _self.facilities : facilities // ignore: cast_nullable_to_non_nullable
as List<Facility>,houseRules: freezed == houseRules ? _self.houseRules : houseRules // ignore: cast_nullable_to_non_nullable
as String?,priceIncludesTax: null == priceIncludesTax ? _self.priceIncludesTax : priceIncludesTax // ignore: cast_nullable_to_non_nullable
as bool,verification: null == verification ? _self.verification : verification // ignore: cast_nullable_to_non_nullable
as VerificationStatus,verificationNote: freezed == verificationNote ? _self.verificationNote : verificationNote // ignore: cast_nullable_to_non_nullable
as String?,verifiedBy: freezed == verifiedBy ? _self.verifiedBy : verifiedBy // ignore: cast_nullable_to_non_nullable
as String?,verifiedAt: freezed == verifiedAt ? _self.verifiedAt : verifiedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,rating: null == rating ? _self.rating : rating // ignore: cast_nullable_to_non_nullable
as double,ratingCount: null == ratingCount ? _self.ratingCount : ratingCount // ignore: cast_nullable_to_non_nullable
as int,createdAt: freezed == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime?,archivedAt: freezed == archivedAt ? _self.archivedAt : archivedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,archivedBy: freezed == archivedBy ? _self.archivedBy : archivedBy // ignore: cast_nullable_to_non_nullable
as String?,archiveReason: freezed == archiveReason ? _self.archiveReason : archiveReason // ignore: cast_nullable_to_non_nullable
as String?,rooms: null == rooms ? _self.rooms : rooms // ignore: cast_nullable_to_non_nullable
as List<Room>,menu: null == menu ? _self.menu : menu // ignore: cast_nullable_to_non_nullable
as List<MenuItem>,promos: null == promos ? _self.promos : promos // ignore: cast_nullable_to_non_nullable
as List<Promo>,
  ));
}

}


/// Adds pattern-matching-related methods to [Venue].
extension VenuePatterns on Venue {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Venue value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Venue() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Venue value)  $default,){
final _that = this;
switch (_that) {
case _Venue():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Venue value)?  $default,){
final _that = this;
switch (_that) {
case _Venue() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String partnerId,  String name,  String area,  String address,  int openMinute,  int closeMinute,  List<int> closedWeekdays,  String? description,  List<String> photos,  List<Facility> facilities,  String? houseRules,  bool priceIncludesTax,  VerificationStatus verification,  String? verificationNote,  String? verifiedBy,  DateTime? verifiedAt,  double rating,  int ratingCount,  DateTime? createdAt,  DateTime? archivedAt,  String? archivedBy,  String? archiveReason,  List<Room> rooms,  List<MenuItem> menu,  List<Promo> promos)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Venue() when $default != null:
return $default(_that.id,_that.partnerId,_that.name,_that.area,_that.address,_that.openMinute,_that.closeMinute,_that.closedWeekdays,_that.description,_that.photos,_that.facilities,_that.houseRules,_that.priceIncludesTax,_that.verification,_that.verificationNote,_that.verifiedBy,_that.verifiedAt,_that.rating,_that.ratingCount,_that.createdAt,_that.archivedAt,_that.archivedBy,_that.archiveReason,_that.rooms,_that.menu,_that.promos);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String partnerId,  String name,  String area,  String address,  int openMinute,  int closeMinute,  List<int> closedWeekdays,  String? description,  List<String> photos,  List<Facility> facilities,  String? houseRules,  bool priceIncludesTax,  VerificationStatus verification,  String? verificationNote,  String? verifiedBy,  DateTime? verifiedAt,  double rating,  int ratingCount,  DateTime? createdAt,  DateTime? archivedAt,  String? archivedBy,  String? archiveReason,  List<Room> rooms,  List<MenuItem> menu,  List<Promo> promos)  $default,) {final _that = this;
switch (_that) {
case _Venue():
return $default(_that.id,_that.partnerId,_that.name,_that.area,_that.address,_that.openMinute,_that.closeMinute,_that.closedWeekdays,_that.description,_that.photos,_that.facilities,_that.houseRules,_that.priceIncludesTax,_that.verification,_that.verificationNote,_that.verifiedBy,_that.verifiedAt,_that.rating,_that.ratingCount,_that.createdAt,_that.archivedAt,_that.archivedBy,_that.archiveReason,_that.rooms,_that.menu,_that.promos);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String partnerId,  String name,  String area,  String address,  int openMinute,  int closeMinute,  List<int> closedWeekdays,  String? description,  List<String> photos,  List<Facility> facilities,  String? houseRules,  bool priceIncludesTax,  VerificationStatus verification,  String? verificationNote,  String? verifiedBy,  DateTime? verifiedAt,  double rating,  int ratingCount,  DateTime? createdAt,  DateTime? archivedAt,  String? archivedBy,  String? archiveReason,  List<Room> rooms,  List<MenuItem> menu,  List<Promo> promos)?  $default,) {final _that = this;
switch (_that) {
case _Venue() when $default != null:
return $default(_that.id,_that.partnerId,_that.name,_that.area,_that.address,_that.openMinute,_that.closeMinute,_that.closedWeekdays,_that.description,_that.photos,_that.facilities,_that.houseRules,_that.priceIncludesTax,_that.verification,_that.verificationNote,_that.verifiedBy,_that.verifiedAt,_that.rating,_that.ratingCount,_that.createdAt,_that.archivedAt,_that.archivedBy,_that.archiveReason,_that.rooms,_that.menu,_that.promos);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Venue extends Venue {
  const _Venue({required this.id, required this.partnerId, required this.name, required this.area, required this.address, required this.openMinute, required this.closeMinute,  List<int> closedWeekdays = const [], this.description,  List<String> photos = const [],  List<Facility> facilities = const [], this.houseRules, this.priceIncludesTax = false, this.verification = VerificationStatus.pending, this.verificationNote, this.verifiedBy, this.verifiedAt, this.rating = 0, this.ratingCount = 0, this.createdAt, this.archivedAt, this.archivedBy, this.archiveReason,  List<Room> rooms = const [],  List<MenuItem> menu = const [],  List<Promo> promos = const []}): _closedWeekdays = closedWeekdays,_photos = photos,_facilities = facilities,_rooms = rooms,_menu = menu,_promos = promos,super._();
  factory _Venue.fromJson(Map<String, dynamic> json) => _$VenueFromJson(json);

@override final  String id;
@override final  String partnerId;
@override final  String name;
@override final  String area;
@override final  String address;
@override final  int openMinute;
@override final  int closeMinute;
 final  List<int> _closedWeekdays;
@override@JsonKey() List<int> get closedWeekdays {
  if (_closedWeekdays is EqualUnmodifiableListView) return _closedWeekdays;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_closedWeekdays);
}

@override final  String? description;
 final  List<String> _photos;
@override@JsonKey() List<String> get photos {
  if (_photos is EqualUnmodifiableListView) return _photos;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_photos);
}

 final  List<Facility> _facilities;
@override@JsonKey() List<Facility> get facilities {
  if (_facilities is EqualUnmodifiableListView) return _facilities;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_facilities);
}

@override final  String? houseRules;
@override@JsonKey() final  bool priceIncludesTax;
@override@JsonKey() final  VerificationStatus verification;
@override final  String? verificationNote;
@override final  String? verifiedBy;
@override final  DateTime? verifiedAt;
@override@JsonKey() final  double rating;
@override@JsonKey() final  int ratingCount;
@override final  DateTime? createdAt;
/// Ditutup mitra / disuspend admin: hilang dari pencarian penyewa.
@override final  DateTime? archivedAt;
/// Siapa yang menutup (mitra pemilik atau admin) dan alasannya (suspend).
@override final  String? archivedBy;
@override final  String? archiveReason;
 final  List<Room> _rooms;
@override@JsonKey() List<Room> get rooms {
  if (_rooms is EqualUnmodifiableListView) return _rooms;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_rooms);
}

 final  List<MenuItem> _menu;
@override@JsonKey() List<MenuItem> get menu {
  if (_menu is EqualUnmodifiableListView) return _menu;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_menu);
}

 final  List<Promo> _promos;
@override@JsonKey() List<Promo> get promos {
  if (_promos is EqualUnmodifiableListView) return _promos;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_promos);
}


/// Create a copy of Venue
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$VenueCopyWith<_Venue> get copyWith => __$VenueCopyWithImpl<_Venue>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$VenueToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Venue&&(identical(other.id, id) || other.id == id)&&(identical(other.partnerId, partnerId) || other.partnerId == partnerId)&&(identical(other.name, name) || other.name == name)&&(identical(other.area, area) || other.area == area)&&(identical(other.address, address) || other.address == address)&&(identical(other.openMinute, openMinute) || other.openMinute == openMinute)&&(identical(other.closeMinute, closeMinute) || other.closeMinute == closeMinute)&&const DeepCollectionEquality().equals(other.closedWeekdays, _closedWeekdays)&&(identical(other.description, description) || other.description == description)&&const DeepCollectionEquality().equals(other.photos, _photos)&&const DeepCollectionEquality().equals(other.facilities, _facilities)&&(identical(other.houseRules, houseRules) || other.houseRules == houseRules)&&(identical(other.priceIncludesTax, priceIncludesTax) || other.priceIncludesTax == priceIncludesTax)&&(identical(other.verification, verification) || other.verification == verification)&&(identical(other.verificationNote, verificationNote) || other.verificationNote == verificationNote)&&(identical(other.verifiedBy, verifiedBy) || other.verifiedBy == verifiedBy)&&(identical(other.verifiedAt, verifiedAt) || other.verifiedAt == verifiedAt)&&(identical(other.rating, rating) || other.rating == rating)&&(identical(other.ratingCount, ratingCount) || other.ratingCount == ratingCount)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.archivedAt, archivedAt) || other.archivedAt == archivedAt)&&(identical(other.archivedBy, archivedBy) || other.archivedBy == archivedBy)&&(identical(other.archiveReason, archiveReason) || other.archiveReason == archiveReason)&&const DeepCollectionEquality().equals(other.rooms, _rooms)&&const DeepCollectionEquality().equals(other.menu, _menu)&&const DeepCollectionEquality().equals(other.promos, _promos));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hashAll([runtimeType,id,partnerId,name,area,address,openMinute,closeMinute,const DeepCollectionEquality().hash(_closedWeekdays),description,const DeepCollectionEquality().hash(_photos),const DeepCollectionEquality().hash(_facilities),houseRules,priceIncludesTax,verification,verificationNote,verifiedBy,verifiedAt,rating,ratingCount,createdAt,archivedAt,archivedBy,archiveReason,const DeepCollectionEquality().hash(_rooms),const DeepCollectionEquality().hash(_menu),const DeepCollectionEquality().hash(_promos)]);
}

@override
String toString() {
    return 'Venue(id: $id, partnerId: $partnerId, name: $name, area: $area, address: $address, openMinute: $openMinute, closeMinute: $closeMinute, closedWeekdays: $closedWeekdays, description: $description, photos: $photos, facilities: $facilities, houseRules: $houseRules, priceIncludesTax: $priceIncludesTax, verification: $verification, verificationNote: $verificationNote, verifiedBy: $verifiedBy, verifiedAt: $verifiedAt, rating: $rating, ratingCount: $ratingCount, createdAt: $createdAt, archivedAt: $archivedAt, archivedBy: $archivedBy, archiveReason: $archiveReason, rooms: $rooms, menu: $menu, promos: $promos)';
}


}

/// @nodoc
abstract mixin class _$VenueCopyWith<$Res> implements $VenueCopyWith<$Res> {
  factory _$VenueCopyWith(_Venue value, $Res Function(_Venue) _then) = __$VenueCopyWithImpl;
@override @useResult
$Res call({
 String id, String partnerId, String name, String area, String address, int openMinute, int closeMinute, List<int> closedWeekdays, String? description, List<String> photos, List<Facility> facilities, String? houseRules, bool priceIncludesTax, VerificationStatus verification, String? verificationNote, String? verifiedBy, DateTime? verifiedAt, double rating, int ratingCount, DateTime? createdAt, DateTime? archivedAt, String? archivedBy, String? archiveReason, List<Room> rooms, List<MenuItem> menu, List<Promo> promos
});




}
/// @nodoc
class __$VenueCopyWithImpl<$Res>
    implements _$VenueCopyWith<$Res> {
  __$VenueCopyWithImpl(this._self, this._then);

  final _Venue _self;
  final $Res Function(_Venue) _then;

/// Create a copy of Venue
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? partnerId = null,Object? name = null,Object? area = null,Object? address = null,Object? openMinute = null,Object? closeMinute = null,Object? closedWeekdays = null,Object? description = freezed,Object? photos = null,Object? facilities = null,Object? houseRules = freezed,Object? priceIncludesTax = null,Object? verification = null,Object? verificationNote = freezed,Object? verifiedBy = freezed,Object? verifiedAt = freezed,Object? rating = null,Object? ratingCount = null,Object? createdAt = freezed,Object? archivedAt = freezed,Object? archivedBy = freezed,Object? archiveReason = freezed,Object? rooms = null,Object? menu = null,Object? promos = null,}) {
  return _then(_Venue(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,partnerId: null == partnerId ? _self.partnerId : partnerId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,area: null == area ? _self.area : area // ignore: cast_nullable_to_non_nullable
as String,address: null == address ? _self.address : address // ignore: cast_nullable_to_non_nullable
as String,openMinute: null == openMinute ? _self.openMinute : openMinute // ignore: cast_nullable_to_non_nullable
as int,closeMinute: null == closeMinute ? _self.closeMinute : closeMinute // ignore: cast_nullable_to_non_nullable
as int,closedWeekdays: null == closedWeekdays ? _self._closedWeekdays : closedWeekdays // ignore: cast_nullable_to_non_nullable
as List<int>,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,photos: null == photos ? _self._photos : photos // ignore: cast_nullable_to_non_nullable
as List<String>,facilities: null == facilities ? _self._facilities : facilities // ignore: cast_nullable_to_non_nullable
as List<Facility>,houseRules: freezed == houseRules ? _self.houseRules : houseRules // ignore: cast_nullable_to_non_nullable
as String?,priceIncludesTax: null == priceIncludesTax ? _self.priceIncludesTax : priceIncludesTax // ignore: cast_nullable_to_non_nullable
as bool,verification: null == verification ? _self.verification : verification // ignore: cast_nullable_to_non_nullable
as VerificationStatus,verificationNote: freezed == verificationNote ? _self.verificationNote : verificationNote // ignore: cast_nullable_to_non_nullable
as String?,verifiedBy: freezed == verifiedBy ? _self.verifiedBy : verifiedBy // ignore: cast_nullable_to_non_nullable
as String?,verifiedAt: freezed == verifiedAt ? _self.verifiedAt : verifiedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,rating: null == rating ? _self.rating : rating // ignore: cast_nullable_to_non_nullable
as double,ratingCount: null == ratingCount ? _self.ratingCount : ratingCount // ignore: cast_nullable_to_non_nullable
as int,createdAt: freezed == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime?,archivedAt: freezed == archivedAt ? _self.archivedAt : archivedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,archivedBy: freezed == archivedBy ? _self.archivedBy : archivedBy // ignore: cast_nullable_to_non_nullable
as String?,archiveReason: freezed == archiveReason ? _self.archiveReason : archiveReason // ignore: cast_nullable_to_non_nullable
as String?,rooms: null == rooms ? _self._rooms : rooms // ignore: cast_nullable_to_non_nullable
as List<Room>,menu: null == menu ? _self._menu : menu // ignore: cast_nullable_to_non_nullable
as List<MenuItem>,promos: null == promos ? _self._promos : promos // ignore: cast_nullable_to_non_nullable
as List<Promo>,
  ));
}


}


/// @nodoc
mixin _$VenueReview {

 String get bookingId; int get value; List<String> get labels; String? get comment; String get reviewerName; bool get anonymous; String? get reply; DateTime? get repliedAt; DateTime get createdAt;
/// Create a copy of VenueReview
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$VenueReviewCopyWith<VenueReview> get copyWith => _$VenueReviewCopyWithImpl<VenueReview>(this as VenueReview, _$identity);

  /// Serializes this VenueReview to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as VenueReview;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is VenueReview&&(identical(other.bookingId, _this.bookingId) || other.bookingId == _this.bookingId)&&(identical(other.value, _this.value) || other.value == _this.value)&&const DeepCollectionEquality().equals(other.labels, _this.labels)&&(identical(other.comment, _this.comment) || other.comment == _this.comment)&&(identical(other.reviewerName, _this.reviewerName) || other.reviewerName == _this.reviewerName)&&(identical(other.anonymous, _this.anonymous) || other.anonymous == _this.anonymous)&&(identical(other.reply, _this.reply) || other.reply == _this.reply)&&(identical(other.repliedAt, _this.repliedAt) || other.repliedAt == _this.repliedAt)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as VenueReview;
  return Object.hash(runtimeType,_this.bookingId,_this.value,const DeepCollectionEquality().hash(_this.labels),_this.comment,_this.reviewerName,_this.anonymous,_this.reply,_this.repliedAt,_this.createdAt);
}

@override
String toString() {
  final _this = this as VenueReview;
  return 'VenueReview(bookingId: ${_this.bookingId}, value: ${_this.value}, labels: ${_this.labels}, comment: ${_this.comment}, reviewerName: ${_this.reviewerName}, anonymous: ${_this.anonymous}, reply: ${_this.reply}, repliedAt: ${_this.repliedAt}, createdAt: ${_this.createdAt})';
}


}

/// @nodoc
abstract mixin class $VenueReviewCopyWith<$Res>  {
  factory $VenueReviewCopyWith(VenueReview value, $Res Function(VenueReview) _then) = _$VenueReviewCopyWithImpl;
@useResult
$Res call({
 String bookingId, int value, List<String> labels, String? comment, String reviewerName, bool anonymous, String? reply, DateTime? repliedAt, DateTime createdAt
});




}
/// @nodoc
class _$VenueReviewCopyWithImpl<$Res>
    implements $VenueReviewCopyWith<$Res> {
  _$VenueReviewCopyWithImpl(this._self, this._then);

  final VenueReview _self;
  final $Res Function(VenueReview) _then;

/// Create a copy of VenueReview
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? bookingId = null,Object? value = null,Object? labels = null,Object? comment = freezed,Object? reviewerName = null,Object? anonymous = null,Object? reply = freezed,Object? repliedAt = freezed,Object? createdAt = null,}) {
  return _then(VenueReview(
bookingId: null == bookingId ? _self.bookingId : bookingId // ignore: cast_nullable_to_non_nullable
as String,value: null == value ? _self.value : value // ignore: cast_nullable_to_non_nullable
as int,labels: null == labels ? _self.labels : labels // ignore: cast_nullable_to_non_nullable
as List<String>,comment: freezed == comment ? _self.comment : comment // ignore: cast_nullable_to_non_nullable
as String?,reviewerName: null == reviewerName ? _self.reviewerName : reviewerName // ignore: cast_nullable_to_non_nullable
as String,anonymous: null == anonymous ? _self.anonymous : anonymous // ignore: cast_nullable_to_non_nullable
as bool,reply: freezed == reply ? _self.reply : reply // ignore: cast_nullable_to_non_nullable
as String?,repliedAt: freezed == repliedAt ? _self.repliedAt : repliedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [VenueReview].
extension VenueReviewPatterns on VenueReview {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _VenueReview value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _VenueReview() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _VenueReview value)  $default,){
final _that = this;
switch (_that) {
case _VenueReview():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _VenueReview value)?  $default,){
final _that = this;
switch (_that) {
case _VenueReview() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String bookingId,  int value,  List<String> labels,  String? comment,  String reviewerName,  bool anonymous,  String? reply,  DateTime? repliedAt,  DateTime createdAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _VenueReview() when $default != null:
return $default(_that.bookingId,_that.value,_that.labels,_that.comment,_that.reviewerName,_that.anonymous,_that.reply,_that.repliedAt,_that.createdAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String bookingId,  int value,  List<String> labels,  String? comment,  String reviewerName,  bool anonymous,  String? reply,  DateTime? repliedAt,  DateTime createdAt)  $default,) {final _that = this;
switch (_that) {
case _VenueReview():
return $default(_that.bookingId,_that.value,_that.labels,_that.comment,_that.reviewerName,_that.anonymous,_that.reply,_that.repliedAt,_that.createdAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String bookingId,  int value,  List<String> labels,  String? comment,  String reviewerName,  bool anonymous,  String? reply,  DateTime? repliedAt,  DateTime createdAt)?  $default,) {final _that = this;
switch (_that) {
case _VenueReview() when $default != null:
return $default(_that.bookingId,_that.value,_that.labels,_that.comment,_that.reviewerName,_that.anonymous,_that.reply,_that.repliedAt,_that.createdAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _VenueReview implements VenueReview {
  const _VenueReview({required this.bookingId, required this.value,  List<String> labels = const [], this.comment, required this.reviewerName, this.anonymous = false, this.reply, this.repliedAt, required this.createdAt}): _labels = labels;
  factory _VenueReview.fromJson(Map<String, dynamic> json) => _$VenueReviewFromJson(json);

@override final  String bookingId;
@override final  int value;
 final  List<String> _labels;
@override@JsonKey() List<String> get labels {
  if (_labels is EqualUnmodifiableListView) return _labels;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_labels);
}

@override final  String? comment;
@override final  String reviewerName;
@override@JsonKey() final  bool anonymous;
@override final  String? reply;
@override final  DateTime? repliedAt;
@override final  DateTime createdAt;

/// Create a copy of VenueReview
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$VenueReviewCopyWith<_VenueReview> get copyWith => __$VenueReviewCopyWithImpl<_VenueReview>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$VenueReviewToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _VenueReview&&(identical(other.bookingId, bookingId) || other.bookingId == bookingId)&&(identical(other.value, value) || other.value == value)&&const DeepCollectionEquality().equals(other.labels, _labels)&&(identical(other.comment, comment) || other.comment == comment)&&(identical(other.reviewerName, reviewerName) || other.reviewerName == reviewerName)&&(identical(other.anonymous, anonymous) || other.anonymous == anonymous)&&(identical(other.reply, reply) || other.reply == reply)&&(identical(other.repliedAt, repliedAt) || other.repliedAt == repliedAt)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,bookingId,value,const DeepCollectionEquality().hash(_labels),comment,reviewerName,anonymous,reply,repliedAt,createdAt);
}

@override
String toString() {
    return 'VenueReview(bookingId: $bookingId, value: $value, labels: $labels, comment: $comment, reviewerName: $reviewerName, anonymous: $anonymous, reply: $reply, repliedAt: $repliedAt, createdAt: $createdAt)';
}


}

/// @nodoc
abstract mixin class _$VenueReviewCopyWith<$Res> implements $VenueReviewCopyWith<$Res> {
  factory _$VenueReviewCopyWith(_VenueReview value, $Res Function(_VenueReview) _then) = __$VenueReviewCopyWithImpl;
@override @useResult
$Res call({
 String bookingId, int value, List<String> labels, String? comment, String reviewerName, bool anonymous, String? reply, DateTime? repliedAt, DateTime createdAt
});




}
/// @nodoc
class __$VenueReviewCopyWithImpl<$Res>
    implements _$VenueReviewCopyWith<$Res> {
  __$VenueReviewCopyWithImpl(this._self, this._then);

  final _VenueReview _self;
  final $Res Function(_VenueReview) _then;

/// Create a copy of VenueReview
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? bookingId = null,Object? value = null,Object? labels = null,Object? comment = freezed,Object? reviewerName = null,Object? anonymous = null,Object? reply = freezed,Object? repliedAt = freezed,Object? createdAt = null,}) {
  return _then(_VenueReview(
bookingId: null == bookingId ? _self.bookingId : bookingId // ignore: cast_nullable_to_non_nullable
as String,value: null == value ? _self.value : value // ignore: cast_nullable_to_non_nullable
as int,labels: null == labels ? _self._labels : labels // ignore: cast_nullable_to_non_nullable
as List<String>,comment: freezed == comment ? _self.comment : comment // ignore: cast_nullable_to_non_nullable
as String?,reviewerName: null == reviewerName ? _self.reviewerName : reviewerName // ignore: cast_nullable_to_non_nullable
as String,anonymous: null == anonymous ? _self.anonymous : anonymous // ignore: cast_nullable_to_non_nullable
as bool,reply: freezed == reply ? _self.reply : reply // ignore: cast_nullable_to_non_nullable
as String?,repliedAt: freezed == repliedAt ? _self.repliedAt : repliedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}

// dart format on
