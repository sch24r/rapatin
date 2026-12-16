// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'account.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$Profile {

 String get id; UserRole get role; String get name; String get email; String? get phone; String? get campus;/// Peran pengelola di tempat (mitra): Pemilik / Manajer / Staf.
 String? get partnerPosition; String? get avatarPath;/// Rekening pencairan (mitra).
 BankAccount? get payoutAccount; DateTime? get createdAt;/// Disuspend admin: tidak bisa masuk. Riwayat tetap.
 DateTime? get suspendedAt; String? get suspendReason;/// Akun dihapus pemiliknya (data pribadi sudah dianonimkan).
 DateTime? get deletedAt;
/// Create a copy of Profile
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ProfileCopyWith<Profile> get copyWith => _$ProfileCopyWithImpl<Profile>(this as Profile, _$identity);

  /// Serializes this Profile to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as Profile;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Profile&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.role, _this.role) || other.role == _this.role)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.email, _this.email) || other.email == _this.email)&&(identical(other.phone, _this.phone) || other.phone == _this.phone)&&(identical(other.campus, _this.campus) || other.campus == _this.campus)&&(identical(other.partnerPosition, _this.partnerPosition) || other.partnerPosition == _this.partnerPosition)&&(identical(other.avatarPath, _this.avatarPath) || other.avatarPath == _this.avatarPath)&&(identical(other.payoutAccount, _this.payoutAccount) || other.payoutAccount == _this.payoutAccount)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.suspendedAt, _this.suspendedAt) || other.suspendedAt == _this.suspendedAt)&&(identical(other.suspendReason, _this.suspendReason) || other.suspendReason == _this.suspendReason)&&(identical(other.deletedAt, _this.deletedAt) || other.deletedAt == _this.deletedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as Profile;
  return Object.hash(runtimeType,_this.id,_this.role,_this.name,_this.email,_this.phone,_this.campus,_this.partnerPosition,_this.avatarPath,_this.payoutAccount,_this.createdAt,_this.suspendedAt,_this.suspendReason,_this.deletedAt);
}

@override
String toString() {
  final _this = this as Profile;
  return 'Profile(id: ${_this.id}, role: ${_this.role}, name: ${_this.name}, email: ${_this.email}, phone: ${_this.phone}, campus: ${_this.campus}, partnerPosition: ${_this.partnerPosition}, avatarPath: ${_this.avatarPath}, payoutAccount: ${_this.payoutAccount}, createdAt: ${_this.createdAt}, suspendedAt: ${_this.suspendedAt}, suspendReason: ${_this.suspendReason}, deletedAt: ${_this.deletedAt})';
}


}

/// @nodoc
abstract mixin class $ProfileCopyWith<$Res>  {
  factory $ProfileCopyWith(Profile value, $Res Function(Profile) _then) = _$ProfileCopyWithImpl;
@useResult
$Res call({
 String id, UserRole role, String name, String email, String? phone, String? campus, String? partnerPosition, String? avatarPath, BankAccount? payoutAccount, DateTime? createdAt, DateTime? suspendedAt, String? suspendReason, DateTime? deletedAt
});


$BankAccountCopyWith<$Res>? get payoutAccount;

}
/// @nodoc
class _$ProfileCopyWithImpl<$Res>
    implements $ProfileCopyWith<$Res> {
  _$ProfileCopyWithImpl(this._self, this._then);

  final Profile _self;
  final $Res Function(Profile) _then;

/// Create a copy of Profile
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? role = null,Object? name = null,Object? email = null,Object? phone = freezed,Object? campus = freezed,Object? partnerPosition = freezed,Object? avatarPath = freezed,Object? payoutAccount = freezed,Object? createdAt = freezed,Object? suspendedAt = freezed,Object? suspendReason = freezed,Object? deletedAt = freezed,}) {
  return _then(Profile(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,role: null == role ? _self.role : role // ignore: cast_nullable_to_non_nullable
as UserRole,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,email: null == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String,phone: freezed == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as String?,campus: freezed == campus ? _self.campus : campus // ignore: cast_nullable_to_non_nullable
as String?,partnerPosition: freezed == partnerPosition ? _self.partnerPosition : partnerPosition // ignore: cast_nullable_to_non_nullable
as String?,avatarPath: freezed == avatarPath ? _self.avatarPath : avatarPath // ignore: cast_nullable_to_non_nullable
as String?,payoutAccount: freezed == payoutAccount ? _self.payoutAccount : payoutAccount // ignore: cast_nullable_to_non_nullable
as BankAccount?,createdAt: freezed == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime?,suspendedAt: freezed == suspendedAt ? _self.suspendedAt : suspendedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,suspendReason: freezed == suspendReason ? _self.suspendReason : suspendReason // ignore: cast_nullable_to_non_nullable
as String?,deletedAt: freezed == deletedAt ? _self.deletedAt : deletedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}
/// Create a copy of Profile
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BankAccountCopyWith<$Res>? get payoutAccount {
    if (_self.payoutAccount == null) {
    return null;
  }

  return $BankAccountCopyWith<$Res>(_self.payoutAccount!, (value) {
    return _then(_self.copyWith(payoutAccount: value));
  });
}
}


/// Adds pattern-matching-related methods to [Profile].
extension ProfilePatterns on Profile {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Profile value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Profile() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Profile value)  $default,){
final _that = this;
switch (_that) {
case _Profile():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Profile value)?  $default,){
final _that = this;
switch (_that) {
case _Profile() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  UserRole role,  String name,  String email,  String? phone,  String? campus,  String? partnerPosition,  String? avatarPath,  BankAccount? payoutAccount,  DateTime? createdAt,  DateTime? suspendedAt,  String? suspendReason,  DateTime? deletedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Profile() when $default != null:
return $default(_that.id,_that.role,_that.name,_that.email,_that.phone,_that.campus,_that.partnerPosition,_that.avatarPath,_that.payoutAccount,_that.createdAt,_that.suspendedAt,_that.suspendReason,_that.deletedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  UserRole role,  String name,  String email,  String? phone,  String? campus,  String? partnerPosition,  String? avatarPath,  BankAccount? payoutAccount,  DateTime? createdAt,  DateTime? suspendedAt,  String? suspendReason,  DateTime? deletedAt)  $default,) {final _that = this;
switch (_that) {
case _Profile():
return $default(_that.id,_that.role,_that.name,_that.email,_that.phone,_that.campus,_that.partnerPosition,_that.avatarPath,_that.payoutAccount,_that.createdAt,_that.suspendedAt,_that.suspendReason,_that.deletedAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  UserRole role,  String name,  String email,  String? phone,  String? campus,  String? partnerPosition,  String? avatarPath,  BankAccount? payoutAccount,  DateTime? createdAt,  DateTime? suspendedAt,  String? suspendReason,  DateTime? deletedAt)?  $default,) {final _that = this;
switch (_that) {
case _Profile() when $default != null:
return $default(_that.id,_that.role,_that.name,_that.email,_that.phone,_that.campus,_that.partnerPosition,_that.avatarPath,_that.payoutAccount,_that.createdAt,_that.suspendedAt,_that.suspendReason,_that.deletedAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Profile extends Profile {
  const _Profile({required this.id, required this.role, required this.name, required this.email, this.phone, this.campus, this.partnerPosition, this.avatarPath, this.payoutAccount, this.createdAt, this.suspendedAt, this.suspendReason, this.deletedAt}): super._();
  factory _Profile.fromJson(Map<String, dynamic> json) => _$ProfileFromJson(json);

@override final  String id;
@override final  UserRole role;
@override final  String name;
@override final  String email;
@override final  String? phone;
@override final  String? campus;
/// Peran pengelola di tempat (mitra): Pemilik / Manajer / Staf.
@override final  String? partnerPosition;
@override final  String? avatarPath;
/// Rekening pencairan (mitra).
@override final  BankAccount? payoutAccount;
@override final  DateTime? createdAt;
/// Disuspend admin: tidak bisa masuk. Riwayat tetap.
@override final  DateTime? suspendedAt;
@override final  String? suspendReason;
/// Akun dihapus pemiliknya (data pribadi sudah dianonimkan).
@override final  DateTime? deletedAt;

/// Create a copy of Profile
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ProfileCopyWith<_Profile> get copyWith => __$ProfileCopyWithImpl<_Profile>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ProfileToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Profile&&(identical(other.id, id) || other.id == id)&&(identical(other.role, role) || other.role == role)&&(identical(other.name, name) || other.name == name)&&(identical(other.email, email) || other.email == email)&&(identical(other.phone, phone) || other.phone == phone)&&(identical(other.campus, campus) || other.campus == campus)&&(identical(other.partnerPosition, partnerPosition) || other.partnerPosition == partnerPosition)&&(identical(other.avatarPath, avatarPath) || other.avatarPath == avatarPath)&&(identical(other.payoutAccount, payoutAccount) || other.payoutAccount == payoutAccount)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.suspendedAt, suspendedAt) || other.suspendedAt == suspendedAt)&&(identical(other.suspendReason, suspendReason) || other.suspendReason == suspendReason)&&(identical(other.deletedAt, deletedAt) || other.deletedAt == deletedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,role,name,email,phone,campus,partnerPosition,avatarPath,payoutAccount,createdAt,suspendedAt,suspendReason,deletedAt);
}

@override
String toString() {
    return 'Profile(id: $id, role: $role, name: $name, email: $email, phone: $phone, campus: $campus, partnerPosition: $partnerPosition, avatarPath: $avatarPath, payoutAccount: $payoutAccount, createdAt: $createdAt, suspendedAt: $suspendedAt, suspendReason: $suspendReason, deletedAt: $deletedAt)';
}


}

/// @nodoc
abstract mixin class _$ProfileCopyWith<$Res> implements $ProfileCopyWith<$Res> {
  factory _$ProfileCopyWith(_Profile value, $Res Function(_Profile) _then) = __$ProfileCopyWithImpl;
@override @useResult
$Res call({
 String id, UserRole role, String name, String email, String? phone, String? campus, String? partnerPosition, String? avatarPath, BankAccount? payoutAccount, DateTime? createdAt, DateTime? suspendedAt, String? suspendReason, DateTime? deletedAt
});


@override $BankAccountCopyWith<$Res>? get payoutAccount;

}
/// @nodoc
class __$ProfileCopyWithImpl<$Res>
    implements _$ProfileCopyWith<$Res> {
  __$ProfileCopyWithImpl(this._self, this._then);

  final _Profile _self;
  final $Res Function(_Profile) _then;

/// Create a copy of Profile
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? role = null,Object? name = null,Object? email = null,Object? phone = freezed,Object? campus = freezed,Object? partnerPosition = freezed,Object? avatarPath = freezed,Object? payoutAccount = freezed,Object? createdAt = freezed,Object? suspendedAt = freezed,Object? suspendReason = freezed,Object? deletedAt = freezed,}) {
  return _then(_Profile(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,role: null == role ? _self.role : role // ignore: cast_nullable_to_non_nullable
as UserRole,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,email: null == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String,phone: freezed == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as String?,campus: freezed == campus ? _self.campus : campus // ignore: cast_nullable_to_non_nullable
as String?,partnerPosition: freezed == partnerPosition ? _self.partnerPosition : partnerPosition // ignore: cast_nullable_to_non_nullable
as String?,avatarPath: freezed == avatarPath ? _self.avatarPath : avatarPath // ignore: cast_nullable_to_non_nullable
as String?,payoutAccount: freezed == payoutAccount ? _self.payoutAccount : payoutAccount // ignore: cast_nullable_to_non_nullable
as BankAccount?,createdAt: freezed == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime?,suspendedAt: freezed == suspendedAt ? _self.suspendedAt : suspendedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,suspendReason: freezed == suspendReason ? _self.suspendReason : suspendReason // ignore: cast_nullable_to_non_nullable
as String?,deletedAt: freezed == deletedAt ? _self.deletedAt : deletedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

/// Create a copy of Profile
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BankAccountCopyWith<$Res>? get payoutAccount {
    if (_self.payoutAccount == null) {
    return null;
  }

  return $BankAccountCopyWith<$Res>(_self.payoutAccount!, (value) {
    return _then(_self.copyWith(payoutAccount: value));
  });
}
}


/// @nodoc
mixin _$Organization {

 String get id; String get ownerId; String get name; String get type; String get position; String? get campus; int? get groupSize; int? get budgetPerPerson; DateTime? get archivedAt;
/// Create a copy of Organization
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OrganizationCopyWith<Organization> get copyWith => _$OrganizationCopyWithImpl<Organization>(this as Organization, _$identity);

  /// Serializes this Organization to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as Organization;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Organization&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.ownerId, _this.ownerId) || other.ownerId == _this.ownerId)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.type, _this.type) || other.type == _this.type)&&(identical(other.position, _this.position) || other.position == _this.position)&&(identical(other.campus, _this.campus) || other.campus == _this.campus)&&(identical(other.groupSize, _this.groupSize) || other.groupSize == _this.groupSize)&&(identical(other.budgetPerPerson, _this.budgetPerPerson) || other.budgetPerPerson == _this.budgetPerPerson)&&(identical(other.archivedAt, _this.archivedAt) || other.archivedAt == _this.archivedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as Organization;
  return Object.hash(runtimeType,_this.id,_this.ownerId,_this.name,_this.type,_this.position,_this.campus,_this.groupSize,_this.budgetPerPerson,_this.archivedAt);
}

@override
String toString() {
  final _this = this as Organization;
  return 'Organization(id: ${_this.id}, ownerId: ${_this.ownerId}, name: ${_this.name}, type: ${_this.type}, position: ${_this.position}, campus: ${_this.campus}, groupSize: ${_this.groupSize}, budgetPerPerson: ${_this.budgetPerPerson}, archivedAt: ${_this.archivedAt})';
}


}

/// @nodoc
abstract mixin class $OrganizationCopyWith<$Res>  {
  factory $OrganizationCopyWith(Organization value, $Res Function(Organization) _then) = _$OrganizationCopyWithImpl;
@useResult
$Res call({
 String id, String ownerId, String name, String type, String position, String? campus, int? groupSize, int? budgetPerPerson, DateTime? archivedAt
});




}
/// @nodoc
class _$OrganizationCopyWithImpl<$Res>
    implements $OrganizationCopyWith<$Res> {
  _$OrganizationCopyWithImpl(this._self, this._then);

  final Organization _self;
  final $Res Function(Organization) _then;

/// Create a copy of Organization
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? ownerId = null,Object? name = null,Object? type = null,Object? position = null,Object? campus = freezed,Object? groupSize = freezed,Object? budgetPerPerson = freezed,Object? archivedAt = freezed,}) {
  return _then(Organization(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,ownerId: null == ownerId ? _self.ownerId : ownerId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as String,position: null == position ? _self.position : position // ignore: cast_nullable_to_non_nullable
as String,campus: freezed == campus ? _self.campus : campus // ignore: cast_nullable_to_non_nullable
as String?,groupSize: freezed == groupSize ? _self.groupSize : groupSize // ignore: cast_nullable_to_non_nullable
as int?,budgetPerPerson: freezed == budgetPerPerson ? _self.budgetPerPerson : budgetPerPerson // ignore: cast_nullable_to_non_nullable
as int?,archivedAt: freezed == archivedAt ? _self.archivedAt : archivedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [Organization].
extension OrganizationPatterns on Organization {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Organization value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Organization() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Organization value)  $default,){
final _that = this;
switch (_that) {
case _Organization():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Organization value)?  $default,){
final _that = this;
switch (_that) {
case _Organization() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String ownerId,  String name,  String type,  String position,  String? campus,  int? groupSize,  int? budgetPerPerson,  DateTime? archivedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Organization() when $default != null:
return $default(_that.id,_that.ownerId,_that.name,_that.type,_that.position,_that.campus,_that.groupSize,_that.budgetPerPerson,_that.archivedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String ownerId,  String name,  String type,  String position,  String? campus,  int? groupSize,  int? budgetPerPerson,  DateTime? archivedAt)  $default,) {final _that = this;
switch (_that) {
case _Organization():
return $default(_that.id,_that.ownerId,_that.name,_that.type,_that.position,_that.campus,_that.groupSize,_that.budgetPerPerson,_that.archivedAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String ownerId,  String name,  String type,  String position,  String? campus,  int? groupSize,  int? budgetPerPerson,  DateTime? archivedAt)?  $default,) {final _that = this;
switch (_that) {
case _Organization() when $default != null:
return $default(_that.id,_that.ownerId,_that.name,_that.type,_that.position,_that.campus,_that.groupSize,_that.budgetPerPerson,_that.archivedAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Organization extends Organization {
  const _Organization({required this.id, required this.ownerId, required this.name, this.type = 'Organisasi', this.position = 'Ketua', this.campus, this.groupSize, this.budgetPerPerson, this.archivedAt}): super._();
  factory _Organization.fromJson(Map<String, dynamic> json) => _$OrganizationFromJson(json);

@override final  String id;
@override final  String ownerId;
@override final  String name;
@override@JsonKey() final  String type;
@override@JsonKey() final  String position;
@override final  String? campus;
@override final  int? groupSize;
@override final  int? budgetPerPerson;
@override final  DateTime? archivedAt;

/// Create a copy of Organization
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$OrganizationCopyWith<_Organization> get copyWith => __$OrganizationCopyWithImpl<_Organization>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$OrganizationToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Organization&&(identical(other.id, id) || other.id == id)&&(identical(other.ownerId, ownerId) || other.ownerId == ownerId)&&(identical(other.name, name) || other.name == name)&&(identical(other.type, type) || other.type == type)&&(identical(other.position, position) || other.position == position)&&(identical(other.campus, campus) || other.campus == campus)&&(identical(other.groupSize, groupSize) || other.groupSize == groupSize)&&(identical(other.budgetPerPerson, budgetPerPerson) || other.budgetPerPerson == budgetPerPerson)&&(identical(other.archivedAt, archivedAt) || other.archivedAt == archivedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,ownerId,name,type,position,campus,groupSize,budgetPerPerson,archivedAt);
}

@override
String toString() {
    return 'Organization(id: $id, ownerId: $ownerId, name: $name, type: $type, position: $position, campus: $campus, groupSize: $groupSize, budgetPerPerson: $budgetPerPerson, archivedAt: $archivedAt)';
}


}

/// @nodoc
abstract mixin class _$OrganizationCopyWith<$Res> implements $OrganizationCopyWith<$Res> {
  factory _$OrganizationCopyWith(_Organization value, $Res Function(_Organization) _then) = __$OrganizationCopyWithImpl;
@override @useResult
$Res call({
 String id, String ownerId, String name, String type, String position, String? campus, int? groupSize, int? budgetPerPerson, DateTime? archivedAt
});




}
/// @nodoc
class __$OrganizationCopyWithImpl<$Res>
    implements _$OrganizationCopyWith<$Res> {
  __$OrganizationCopyWithImpl(this._self, this._then);

  final _Organization _self;
  final $Res Function(_Organization) _then;

/// Create a copy of Organization
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? ownerId = null,Object? name = null,Object? type = null,Object? position = null,Object? campus = freezed,Object? groupSize = freezed,Object? budgetPerPerson = freezed,Object? archivedAt = freezed,}) {
  return _then(_Organization(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,ownerId: null == ownerId ? _self.ownerId : ownerId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as String,position: null == position ? _self.position : position // ignore: cast_nullable_to_non_nullable
as String,campus: freezed == campus ? _self.campus : campus // ignore: cast_nullable_to_non_nullable
as String?,groupSize: freezed == groupSize ? _self.groupSize : groupSize // ignore: cast_nullable_to_non_nullable
as int?,budgetPerPerson: freezed == budgetPerPerson ? _self.budgetPerPerson : budgetPerPerson // ignore: cast_nullable_to_non_nullable
as int?,archivedAt: freezed == archivedAt ? _self.archivedAt : archivedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}


/// @nodoc
mixin _$PaymentSettings {

/// Teks EMV QRIS statis. `null` = belum ada → penyewa tidak bisa bertransaksi.
 String? get qrisEmv; String? get merchantName; String? get nmid;/// Versi QRIS aktif (transaksi baru mengunci versi ini).
 String? get qrisVersionId; String? get updatedBy; DateTime? get updatedAt;/// Rekening Rapatin untuk transfer keluar (refund & pencairan).
 BankAccount? get disbursementAccount;
/// Create a copy of PaymentSettings
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PaymentSettingsCopyWith<PaymentSettings> get copyWith => _$PaymentSettingsCopyWithImpl<PaymentSettings>(this as PaymentSettings, _$identity);

  /// Serializes this PaymentSettings to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as PaymentSettings;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PaymentSettings&&(identical(other.qrisEmv, _this.qrisEmv) || other.qrisEmv == _this.qrisEmv)&&(identical(other.merchantName, _this.merchantName) || other.merchantName == _this.merchantName)&&(identical(other.nmid, _this.nmid) || other.nmid == _this.nmid)&&(identical(other.qrisVersionId, _this.qrisVersionId) || other.qrisVersionId == _this.qrisVersionId)&&(identical(other.updatedBy, _this.updatedBy) || other.updatedBy == _this.updatedBy)&&(identical(other.updatedAt, _this.updatedAt) || other.updatedAt == _this.updatedAt)&&(identical(other.disbursementAccount, _this.disbursementAccount) || other.disbursementAccount == _this.disbursementAccount));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as PaymentSettings;
  return Object.hash(runtimeType,_this.qrisEmv,_this.merchantName,_this.nmid,_this.qrisVersionId,_this.updatedBy,_this.updatedAt,_this.disbursementAccount);
}

@override
String toString() {
  final _this = this as PaymentSettings;
  return 'PaymentSettings(qrisEmv: ${_this.qrisEmv}, merchantName: ${_this.merchantName}, nmid: ${_this.nmid}, qrisVersionId: ${_this.qrisVersionId}, updatedBy: ${_this.updatedBy}, updatedAt: ${_this.updatedAt}, disbursementAccount: ${_this.disbursementAccount})';
}


}

/// @nodoc
abstract mixin class $PaymentSettingsCopyWith<$Res>  {
  factory $PaymentSettingsCopyWith(PaymentSettings value, $Res Function(PaymentSettings) _then) = _$PaymentSettingsCopyWithImpl;
@useResult
$Res call({
 String? qrisEmv, String? merchantName, String? nmid, String? qrisVersionId, String? updatedBy, DateTime? updatedAt, BankAccount? disbursementAccount
});


$BankAccountCopyWith<$Res>? get disbursementAccount;

}
/// @nodoc
class _$PaymentSettingsCopyWithImpl<$Res>
    implements $PaymentSettingsCopyWith<$Res> {
  _$PaymentSettingsCopyWithImpl(this._self, this._then);

  final PaymentSettings _self;
  final $Res Function(PaymentSettings) _then;

/// Create a copy of PaymentSettings
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? qrisEmv = freezed,Object? merchantName = freezed,Object? nmid = freezed,Object? qrisVersionId = freezed,Object? updatedBy = freezed,Object? updatedAt = freezed,Object? disbursementAccount = freezed,}) {
  return _then(PaymentSettings(
qrisEmv: freezed == qrisEmv ? _self.qrisEmv : qrisEmv // ignore: cast_nullable_to_non_nullable
as String?,merchantName: freezed == merchantName ? _self.merchantName : merchantName // ignore: cast_nullable_to_non_nullable
as String?,nmid: freezed == nmid ? _self.nmid : nmid // ignore: cast_nullable_to_non_nullable
as String?,qrisVersionId: freezed == qrisVersionId ? _self.qrisVersionId : qrisVersionId // ignore: cast_nullable_to_non_nullable
as String?,updatedBy: freezed == updatedBy ? _self.updatedBy : updatedBy // ignore: cast_nullable_to_non_nullable
as String?,updatedAt: freezed == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,disbursementAccount: freezed == disbursementAccount ? _self.disbursementAccount : disbursementAccount // ignore: cast_nullable_to_non_nullable
as BankAccount?,
  ));
}
/// Create a copy of PaymentSettings
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BankAccountCopyWith<$Res>? get disbursementAccount {
    if (_self.disbursementAccount == null) {
    return null;
  }

  return $BankAccountCopyWith<$Res>(_self.disbursementAccount!, (value) {
    return _then(_self.copyWith(disbursementAccount: value));
  });
}
}


/// Adds pattern-matching-related methods to [PaymentSettings].
extension PaymentSettingsPatterns on PaymentSettings {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PaymentSettings value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PaymentSettings() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PaymentSettings value)  $default,){
final _that = this;
switch (_that) {
case _PaymentSettings():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PaymentSettings value)?  $default,){
final _that = this;
switch (_that) {
case _PaymentSettings() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String? qrisEmv,  String? merchantName,  String? nmid,  String? qrisVersionId,  String? updatedBy,  DateTime? updatedAt,  BankAccount? disbursementAccount)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PaymentSettings() when $default != null:
return $default(_that.qrisEmv,_that.merchantName,_that.nmid,_that.qrisVersionId,_that.updatedBy,_that.updatedAt,_that.disbursementAccount);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String? qrisEmv,  String? merchantName,  String? nmid,  String? qrisVersionId,  String? updatedBy,  DateTime? updatedAt,  BankAccount? disbursementAccount)  $default,) {final _that = this;
switch (_that) {
case _PaymentSettings():
return $default(_that.qrisEmv,_that.merchantName,_that.nmid,_that.qrisVersionId,_that.updatedBy,_that.updatedAt,_that.disbursementAccount);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String? qrisEmv,  String? merchantName,  String? nmid,  String? qrisVersionId,  String? updatedBy,  DateTime? updatedAt,  BankAccount? disbursementAccount)?  $default,) {final _that = this;
switch (_that) {
case _PaymentSettings() when $default != null:
return $default(_that.qrisEmv,_that.merchantName,_that.nmid,_that.qrisVersionId,_that.updatedBy,_that.updatedAt,_that.disbursementAccount);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _PaymentSettings extends PaymentSettings {
  const _PaymentSettings({this.qrisEmv, this.merchantName, this.nmid, this.qrisVersionId, this.updatedBy, this.updatedAt, this.disbursementAccount}): super._();
  factory _PaymentSettings.fromJson(Map<String, dynamic> json) => _$PaymentSettingsFromJson(json);

/// Teks EMV QRIS statis. `null` = belum ada → penyewa tidak bisa bertransaksi.
@override final  String? qrisEmv;
@override final  String? merchantName;
@override final  String? nmid;
/// Versi QRIS aktif (transaksi baru mengunci versi ini).
@override final  String? qrisVersionId;
@override final  String? updatedBy;
@override final  DateTime? updatedAt;
/// Rekening Rapatin untuk transfer keluar (refund & pencairan).
@override final  BankAccount? disbursementAccount;

/// Create a copy of PaymentSettings
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PaymentSettingsCopyWith<_PaymentSettings> get copyWith => __$PaymentSettingsCopyWithImpl<_PaymentSettings>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PaymentSettingsToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _PaymentSettings&&(identical(other.qrisEmv, qrisEmv) || other.qrisEmv == qrisEmv)&&(identical(other.merchantName, merchantName) || other.merchantName == merchantName)&&(identical(other.nmid, nmid) || other.nmid == nmid)&&(identical(other.qrisVersionId, qrisVersionId) || other.qrisVersionId == qrisVersionId)&&(identical(other.updatedBy, updatedBy) || other.updatedBy == updatedBy)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt)&&(identical(other.disbursementAccount, disbursementAccount) || other.disbursementAccount == disbursementAccount));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,qrisEmv,merchantName,nmid,qrisVersionId,updatedBy,updatedAt,disbursementAccount);
}

@override
String toString() {
    return 'PaymentSettings(qrisEmv: $qrisEmv, merchantName: $merchantName, nmid: $nmid, qrisVersionId: $qrisVersionId, updatedBy: $updatedBy, updatedAt: $updatedAt, disbursementAccount: $disbursementAccount)';
}


}

/// @nodoc
abstract mixin class _$PaymentSettingsCopyWith<$Res> implements $PaymentSettingsCopyWith<$Res> {
  factory _$PaymentSettingsCopyWith(_PaymentSettings value, $Res Function(_PaymentSettings) _then) = __$PaymentSettingsCopyWithImpl;
@override @useResult
$Res call({
 String? qrisEmv, String? merchantName, String? nmid, String? qrisVersionId, String? updatedBy, DateTime? updatedAt, BankAccount? disbursementAccount
});


@override $BankAccountCopyWith<$Res>? get disbursementAccount;

}
/// @nodoc
class __$PaymentSettingsCopyWithImpl<$Res>
    implements _$PaymentSettingsCopyWith<$Res> {
  __$PaymentSettingsCopyWithImpl(this._self, this._then);

  final _PaymentSettings _self;
  final $Res Function(_PaymentSettings) _then;

/// Create a copy of PaymentSettings
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? qrisEmv = freezed,Object? merchantName = freezed,Object? nmid = freezed,Object? qrisVersionId = freezed,Object? updatedBy = freezed,Object? updatedAt = freezed,Object? disbursementAccount = freezed,}) {
  return _then(_PaymentSettings(
qrisEmv: freezed == qrisEmv ? _self.qrisEmv : qrisEmv // ignore: cast_nullable_to_non_nullable
as String?,merchantName: freezed == merchantName ? _self.merchantName : merchantName // ignore: cast_nullable_to_non_nullable
as String?,nmid: freezed == nmid ? _self.nmid : nmid // ignore: cast_nullable_to_non_nullable
as String?,qrisVersionId: freezed == qrisVersionId ? _self.qrisVersionId : qrisVersionId // ignore: cast_nullable_to_non_nullable
as String?,updatedBy: freezed == updatedBy ? _self.updatedBy : updatedBy // ignore: cast_nullable_to_non_nullable
as String?,updatedAt: freezed == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,disbursementAccount: freezed == disbursementAccount ? _self.disbursementAccount : disbursementAccount // ignore: cast_nullable_to_non_nullable
as BankAccount?,
  ));
}

/// Create a copy of PaymentSettings
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BankAccountCopyWith<$Res>? get disbursementAccount {
    if (_self.disbursementAccount == null) {
    return null;
  }

  return $BankAccountCopyWith<$Res>(_self.disbursementAccount!, (value) {
    return _then(_self.copyWith(disbursementAccount: value));
  });
}
}


/// @nodoc
mixin _$AppNotification {

 String get id; String get recipientId; NotificationType get type; String get title; String get body; DateTime get createdAt; String? get bookingId; Map<String, dynamic> get data; DateTime? get readAt;/// Disembunyikan pengguna ("hapus"); baris tetap ada.
 DateTime? get dismissedAt;
/// Create a copy of AppNotification
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AppNotificationCopyWith<AppNotification> get copyWith => _$AppNotificationCopyWithImpl<AppNotification>(this as AppNotification, _$identity);

  /// Serializes this AppNotification to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as AppNotification;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AppNotification&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.recipientId, _this.recipientId) || other.recipientId == _this.recipientId)&&(identical(other.type, _this.type) || other.type == _this.type)&&(identical(other.title, _this.title) || other.title == _this.title)&&(identical(other.body, _this.body) || other.body == _this.body)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.bookingId, _this.bookingId) || other.bookingId == _this.bookingId)&&const DeepCollectionEquality().equals(other.data, _this.data)&&(identical(other.readAt, _this.readAt) || other.readAt == _this.readAt)&&(identical(other.dismissedAt, _this.dismissedAt) || other.dismissedAt == _this.dismissedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as AppNotification;
  return Object.hash(runtimeType,_this.id,_this.recipientId,_this.type,_this.title,_this.body,_this.createdAt,_this.bookingId,const DeepCollectionEquality().hash(_this.data),_this.readAt,_this.dismissedAt);
}

@override
String toString() {
  final _this = this as AppNotification;
  return 'AppNotification(id: ${_this.id}, recipientId: ${_this.recipientId}, type: ${_this.type}, title: ${_this.title}, body: ${_this.body}, createdAt: ${_this.createdAt}, bookingId: ${_this.bookingId}, data: ${_this.data}, readAt: ${_this.readAt}, dismissedAt: ${_this.dismissedAt})';
}


}

/// @nodoc
abstract mixin class $AppNotificationCopyWith<$Res>  {
  factory $AppNotificationCopyWith(AppNotification value, $Res Function(AppNotification) _then) = _$AppNotificationCopyWithImpl;
@useResult
$Res call({
 String id, String recipientId, NotificationType type, String title, String body, DateTime createdAt, String? bookingId, Map<String, dynamic> data, DateTime? readAt, DateTime? dismissedAt
});




}
/// @nodoc
class _$AppNotificationCopyWithImpl<$Res>
    implements $AppNotificationCopyWith<$Res> {
  _$AppNotificationCopyWithImpl(this._self, this._then);

  final AppNotification _self;
  final $Res Function(AppNotification) _then;

/// Create a copy of AppNotification
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? recipientId = null,Object? type = null,Object? title = null,Object? body = null,Object? createdAt = null,Object? bookingId = freezed,Object? data = null,Object? readAt = freezed,Object? dismissedAt = freezed,}) {
  return _then(AppNotification(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,recipientId: null == recipientId ? _self.recipientId : recipientId // ignore: cast_nullable_to_non_nullable
as String,type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as NotificationType,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,body: null == body ? _self.body : body // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,bookingId: freezed == bookingId ? _self.bookingId : bookingId // ignore: cast_nullable_to_non_nullable
as String?,data: null == data ? _self.data : data // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>,readAt: freezed == readAt ? _self.readAt : readAt // ignore: cast_nullable_to_non_nullable
as DateTime?,dismissedAt: freezed == dismissedAt ? _self.dismissedAt : dismissedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [AppNotification].
extension AppNotificationPatterns on AppNotification {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AppNotification value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AppNotification() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AppNotification value)  $default,){
final _that = this;
switch (_that) {
case _AppNotification():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AppNotification value)?  $default,){
final _that = this;
switch (_that) {
case _AppNotification() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String recipientId,  NotificationType type,  String title,  String body,  DateTime createdAt,  String? bookingId,  Map<String, dynamic> data,  DateTime? readAt,  DateTime? dismissedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AppNotification() when $default != null:
return $default(_that.id,_that.recipientId,_that.type,_that.title,_that.body,_that.createdAt,_that.bookingId,_that.data,_that.readAt,_that.dismissedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String recipientId,  NotificationType type,  String title,  String body,  DateTime createdAt,  String? bookingId,  Map<String, dynamic> data,  DateTime? readAt,  DateTime? dismissedAt)  $default,) {final _that = this;
switch (_that) {
case _AppNotification():
return $default(_that.id,_that.recipientId,_that.type,_that.title,_that.body,_that.createdAt,_that.bookingId,_that.data,_that.readAt,_that.dismissedAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String recipientId,  NotificationType type,  String title,  String body,  DateTime createdAt,  String? bookingId,  Map<String, dynamic> data,  DateTime? readAt,  DateTime? dismissedAt)?  $default,) {final _that = this;
switch (_that) {
case _AppNotification() when $default != null:
return $default(_that.id,_that.recipientId,_that.type,_that.title,_that.body,_that.createdAt,_that.bookingId,_that.data,_that.readAt,_that.dismissedAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _AppNotification extends AppNotification {
  const _AppNotification({required this.id, required this.recipientId, required this.type, required this.title, required this.body, required this.createdAt, this.bookingId,  Map<String, dynamic> data = const {}, this.readAt, this.dismissedAt}): _data = data,super._();
  factory _AppNotification.fromJson(Map<String, dynamic> json) => _$AppNotificationFromJson(json);

@override final  String id;
@override final  String recipientId;
@override final  NotificationType type;
@override final  String title;
@override final  String body;
@override final  DateTime createdAt;
@override final  String? bookingId;
 final  Map<String, dynamic> _data;
@override@JsonKey() Map<String, dynamic> get data {
  if (_data is EqualUnmodifiableMapView) return _data;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_data);
}

@override final  DateTime? readAt;
/// Disembunyikan pengguna ("hapus"); baris tetap ada.
@override final  DateTime? dismissedAt;

/// Create a copy of AppNotification
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AppNotificationCopyWith<_AppNotification> get copyWith => __$AppNotificationCopyWithImpl<_AppNotification>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$AppNotificationToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _AppNotification&&(identical(other.id, id) || other.id == id)&&(identical(other.recipientId, recipientId) || other.recipientId == recipientId)&&(identical(other.type, type) || other.type == type)&&(identical(other.title, title) || other.title == title)&&(identical(other.body, body) || other.body == body)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.bookingId, bookingId) || other.bookingId == bookingId)&&const DeepCollectionEquality().equals(other.data, _data)&&(identical(other.readAt, readAt) || other.readAt == readAt)&&(identical(other.dismissedAt, dismissedAt) || other.dismissedAt == dismissedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,recipientId,type,title,body,createdAt,bookingId,const DeepCollectionEquality().hash(_data),readAt,dismissedAt);
}

@override
String toString() {
    return 'AppNotification(id: $id, recipientId: $recipientId, type: $type, title: $title, body: $body, createdAt: $createdAt, bookingId: $bookingId, data: $data, readAt: $readAt, dismissedAt: $dismissedAt)';
}


}

/// @nodoc
abstract mixin class _$AppNotificationCopyWith<$Res> implements $AppNotificationCopyWith<$Res> {
  factory _$AppNotificationCopyWith(_AppNotification value, $Res Function(_AppNotification) _then) = __$AppNotificationCopyWithImpl;
@override @useResult
$Res call({
 String id, String recipientId, NotificationType type, String title, String body, DateTime createdAt, String? bookingId, Map<String, dynamic> data, DateTime? readAt, DateTime? dismissedAt
});




}
/// @nodoc
class __$AppNotificationCopyWithImpl<$Res>
    implements _$AppNotificationCopyWith<$Res> {
  __$AppNotificationCopyWithImpl(this._self, this._then);

  final _AppNotification _self;
  final $Res Function(_AppNotification) _then;

/// Create a copy of AppNotification
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? recipientId = null,Object? type = null,Object? title = null,Object? body = null,Object? createdAt = null,Object? bookingId = freezed,Object? data = null,Object? readAt = freezed,Object? dismissedAt = freezed,}) {
  return _then(_AppNotification(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,recipientId: null == recipientId ? _self.recipientId : recipientId // ignore: cast_nullable_to_non_nullable
as String,type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as NotificationType,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,body: null == body ? _self.body : body // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,bookingId: freezed == bookingId ? _self.bookingId : bookingId // ignore: cast_nullable_to_non_nullable
as String?,data: null == data ? _self._data : data // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>,readAt: freezed == readAt ? _self.readAt : readAt // ignore: cast_nullable_to_non_nullable
as DateTime?,dismissedAt: freezed == dismissedAt ? _self.dismissedAt : dismissedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}


/// @nodoc
mixin _$AdminLog {

 String get id; String get adminId; String get action; String get tableName; String get rowId; DateTime get createdAt; String? get note;
/// Create a copy of AdminLog
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AdminLogCopyWith<AdminLog> get copyWith => _$AdminLogCopyWithImpl<AdminLog>(this as AdminLog, _$identity);

  /// Serializes this AdminLog to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as AdminLog;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AdminLog&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.adminId, _this.adminId) || other.adminId == _this.adminId)&&(identical(other.action, _this.action) || other.action == _this.action)&&(identical(other.tableName, _this.tableName) || other.tableName == _this.tableName)&&(identical(other.rowId, _this.rowId) || other.rowId == _this.rowId)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.note, _this.note) || other.note == _this.note));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as AdminLog;
  return Object.hash(runtimeType,_this.id,_this.adminId,_this.action,_this.tableName,_this.rowId,_this.createdAt,_this.note);
}

@override
String toString() {
  final _this = this as AdminLog;
  return 'AdminLog(id: ${_this.id}, adminId: ${_this.adminId}, action: ${_this.action}, tableName: ${_this.tableName}, rowId: ${_this.rowId}, createdAt: ${_this.createdAt}, note: ${_this.note})';
}


}

/// @nodoc
abstract mixin class $AdminLogCopyWith<$Res>  {
  factory $AdminLogCopyWith(AdminLog value, $Res Function(AdminLog) _then) = _$AdminLogCopyWithImpl;
@useResult
$Res call({
 String id, String adminId, String action, String tableName, String rowId, DateTime createdAt, String? note
});




}
/// @nodoc
class _$AdminLogCopyWithImpl<$Res>
    implements $AdminLogCopyWith<$Res> {
  _$AdminLogCopyWithImpl(this._self, this._then);

  final AdminLog _self;
  final $Res Function(AdminLog) _then;

/// Create a copy of AdminLog
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? adminId = null,Object? action = null,Object? tableName = null,Object? rowId = null,Object? createdAt = null,Object? note = freezed,}) {
  return _then(AdminLog(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,adminId: null == adminId ? _self.adminId : adminId // ignore: cast_nullable_to_non_nullable
as String,action: null == action ? _self.action : action // ignore: cast_nullable_to_non_nullable
as String,tableName: null == tableName ? _self.tableName : tableName // ignore: cast_nullable_to_non_nullable
as String,rowId: null == rowId ? _self.rowId : rowId // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [AdminLog].
extension AdminLogPatterns on AdminLog {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AdminLog value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AdminLog() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AdminLog value)  $default,){
final _that = this;
switch (_that) {
case _AdminLog():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AdminLog value)?  $default,){
final _that = this;
switch (_that) {
case _AdminLog() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String adminId,  String action,  String tableName,  String rowId,  DateTime createdAt,  String? note)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AdminLog() when $default != null:
return $default(_that.id,_that.adminId,_that.action,_that.tableName,_that.rowId,_that.createdAt,_that.note);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String adminId,  String action,  String tableName,  String rowId,  DateTime createdAt,  String? note)  $default,) {final _that = this;
switch (_that) {
case _AdminLog():
return $default(_that.id,_that.adminId,_that.action,_that.tableName,_that.rowId,_that.createdAt,_that.note);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String adminId,  String action,  String tableName,  String rowId,  DateTime createdAt,  String? note)?  $default,) {final _that = this;
switch (_that) {
case _AdminLog() when $default != null:
return $default(_that.id,_that.adminId,_that.action,_that.tableName,_that.rowId,_that.createdAt,_that.note);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _AdminLog implements AdminLog {
  const _AdminLog({required this.id, required this.adminId, required this.action, required this.tableName, required this.rowId, required this.createdAt, this.note});
  factory _AdminLog.fromJson(Map<String, dynamic> json) => _$AdminLogFromJson(json);

@override final  String id;
@override final  String adminId;
@override final  String action;
@override final  String tableName;
@override final  String rowId;
@override final  DateTime createdAt;
@override final  String? note;

/// Create a copy of AdminLog
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AdminLogCopyWith<_AdminLog> get copyWith => __$AdminLogCopyWithImpl<_AdminLog>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$AdminLogToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _AdminLog&&(identical(other.id, id) || other.id == id)&&(identical(other.adminId, adminId) || other.adminId == adminId)&&(identical(other.action, action) || other.action == action)&&(identical(other.tableName, tableName) || other.tableName == tableName)&&(identical(other.rowId, rowId) || other.rowId == rowId)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.note, note) || other.note == note));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,adminId,action,tableName,rowId,createdAt,note);
}

@override
String toString() {
    return 'AdminLog(id: $id, adminId: $adminId, action: $action, tableName: $tableName, rowId: $rowId, createdAt: $createdAt, note: $note)';
}


}

/// @nodoc
abstract mixin class _$AdminLogCopyWith<$Res> implements $AdminLogCopyWith<$Res> {
  factory _$AdminLogCopyWith(_AdminLog value, $Res Function(_AdminLog) _then) = __$AdminLogCopyWithImpl;
@override @useResult
$Res call({
 String id, String adminId, String action, String tableName, String rowId, DateTime createdAt, String? note
});




}
/// @nodoc
class __$AdminLogCopyWithImpl<$Res>
    implements _$AdminLogCopyWith<$Res> {
  __$AdminLogCopyWithImpl(this._self, this._then);

  final _AdminLog _self;
  final $Res Function(_AdminLog) _then;

/// Create a copy of AdminLog
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? adminId = null,Object? action = null,Object? tableName = null,Object? rowId = null,Object? createdAt = null,Object? note = freezed,}) {
  return _then(_AdminLog(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,adminId: null == adminId ? _self.adminId : adminId // ignore: cast_nullable_to_non_nullable
as String,action: null == action ? _self.action : action // ignore: cast_nullable_to_non_nullable
as String,tableName: null == tableName ? _self.tableName : tableName // ignore: cast_nullable_to_non_nullable
as String,rowId: null == rowId ? _self.rowId : rowId // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$QrisVersion {

 String get id; String get qrisEmv; String? get merchantName; String? get nmid; DateTime get createdAt;
/// Create a copy of QrisVersion
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$QrisVersionCopyWith<QrisVersion> get copyWith => _$QrisVersionCopyWithImpl<QrisVersion>(this as QrisVersion, _$identity);

  /// Serializes this QrisVersion to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as QrisVersion;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is QrisVersion&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.qrisEmv, _this.qrisEmv) || other.qrisEmv == _this.qrisEmv)&&(identical(other.merchantName, _this.merchantName) || other.merchantName == _this.merchantName)&&(identical(other.nmid, _this.nmid) || other.nmid == _this.nmid)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as QrisVersion;
  return Object.hash(runtimeType,_this.id,_this.qrisEmv,_this.merchantName,_this.nmid,_this.createdAt);
}

@override
String toString() {
  final _this = this as QrisVersion;
  return 'QrisVersion(id: ${_this.id}, qrisEmv: ${_this.qrisEmv}, merchantName: ${_this.merchantName}, nmid: ${_this.nmid}, createdAt: ${_this.createdAt})';
}


}

/// @nodoc
abstract mixin class $QrisVersionCopyWith<$Res>  {
  factory $QrisVersionCopyWith(QrisVersion value, $Res Function(QrisVersion) _then) = _$QrisVersionCopyWithImpl;
@useResult
$Res call({
 String id, String qrisEmv, String? merchantName, String? nmid, DateTime createdAt
});




}
/// @nodoc
class _$QrisVersionCopyWithImpl<$Res>
    implements $QrisVersionCopyWith<$Res> {
  _$QrisVersionCopyWithImpl(this._self, this._then);

  final QrisVersion _self;
  final $Res Function(QrisVersion) _then;

/// Create a copy of QrisVersion
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? qrisEmv = null,Object? merchantName = freezed,Object? nmid = freezed,Object? createdAt = null,}) {
  return _then(QrisVersion(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,qrisEmv: null == qrisEmv ? _self.qrisEmv : qrisEmv // ignore: cast_nullable_to_non_nullable
as String,merchantName: freezed == merchantName ? _self.merchantName : merchantName // ignore: cast_nullable_to_non_nullable
as String?,nmid: freezed == nmid ? _self.nmid : nmid // ignore: cast_nullable_to_non_nullable
as String?,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [QrisVersion].
extension QrisVersionPatterns on QrisVersion {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _QrisVersion value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _QrisVersion() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _QrisVersion value)  $default,){
final _that = this;
switch (_that) {
case _QrisVersion():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _QrisVersion value)?  $default,){
final _that = this;
switch (_that) {
case _QrisVersion() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String qrisEmv,  String? merchantName,  String? nmid,  DateTime createdAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _QrisVersion() when $default != null:
return $default(_that.id,_that.qrisEmv,_that.merchantName,_that.nmid,_that.createdAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String qrisEmv,  String? merchantName,  String? nmid,  DateTime createdAt)  $default,) {final _that = this;
switch (_that) {
case _QrisVersion():
return $default(_that.id,_that.qrisEmv,_that.merchantName,_that.nmid,_that.createdAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String qrisEmv,  String? merchantName,  String? nmid,  DateTime createdAt)?  $default,) {final _that = this;
switch (_that) {
case _QrisVersion() when $default != null:
return $default(_that.id,_that.qrisEmv,_that.merchantName,_that.nmid,_that.createdAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _QrisVersion implements QrisVersion {
  const _QrisVersion({required this.id, required this.qrisEmv, this.merchantName, this.nmid, required this.createdAt});
  factory _QrisVersion.fromJson(Map<String, dynamic> json) => _$QrisVersionFromJson(json);

@override final  String id;
@override final  String qrisEmv;
@override final  String? merchantName;
@override final  String? nmid;
@override final  DateTime createdAt;

/// Create a copy of QrisVersion
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$QrisVersionCopyWith<_QrisVersion> get copyWith => __$QrisVersionCopyWithImpl<_QrisVersion>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$QrisVersionToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _QrisVersion&&(identical(other.id, id) || other.id == id)&&(identical(other.qrisEmv, qrisEmv) || other.qrisEmv == qrisEmv)&&(identical(other.merchantName, merchantName) || other.merchantName == merchantName)&&(identical(other.nmid, nmid) || other.nmid == nmid)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,qrisEmv,merchantName,nmid,createdAt);
}

@override
String toString() {
    return 'QrisVersion(id: $id, qrisEmv: $qrisEmv, merchantName: $merchantName, nmid: $nmid, createdAt: $createdAt)';
}


}

/// @nodoc
abstract mixin class _$QrisVersionCopyWith<$Res> implements $QrisVersionCopyWith<$Res> {
  factory _$QrisVersionCopyWith(_QrisVersion value, $Res Function(_QrisVersion) _then) = __$QrisVersionCopyWithImpl;
@override @useResult
$Res call({
 String id, String qrisEmv, String? merchantName, String? nmid, DateTime createdAt
});




}
/// @nodoc
class __$QrisVersionCopyWithImpl<$Res>
    implements _$QrisVersionCopyWith<$Res> {
  __$QrisVersionCopyWithImpl(this._self, this._then);

  final _QrisVersion _self;
  final $Res Function(_QrisVersion) _then;

/// Create a copy of QrisVersion
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? qrisEmv = null,Object? merchantName = freezed,Object? nmid = freezed,Object? createdAt = null,}) {
  return _then(_QrisVersion(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,qrisEmv: null == qrisEmv ? _self.qrisEmv : qrisEmv // ignore: cast_nullable_to_non_nullable
as String,merchantName: freezed == merchantName ? _self.merchantName : merchantName // ignore: cast_nullable_to_non_nullable
as String?,nmid: freezed == nmid ? _self.nmid : nmid // ignore: cast_nullable_to_non_nullable
as String?,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}


/// @nodoc
mixin _$RecipientCorrection {

 String get id; RecipientKind get kind; String get itemId; String get bookingId; String get ownerId; String get threadId; String get lastMessageId; String? get oldBank; String? get oldAccountNumber; String? get oldAccountName; String get newBank; String get newAccountNumber; String get newAccountName; String get reason; String get adminId; DateTime get createdAt;
/// Create a copy of RecipientCorrection
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RecipientCorrectionCopyWith<RecipientCorrection> get copyWith => _$RecipientCorrectionCopyWithImpl<RecipientCorrection>(this as RecipientCorrection, _$identity);

  /// Serializes this RecipientCorrection to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as RecipientCorrection;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RecipientCorrection&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.kind, _this.kind) || other.kind == _this.kind)&&(identical(other.itemId, _this.itemId) || other.itemId == _this.itemId)&&(identical(other.bookingId, _this.bookingId) || other.bookingId == _this.bookingId)&&(identical(other.ownerId, _this.ownerId) || other.ownerId == _this.ownerId)&&(identical(other.threadId, _this.threadId) || other.threadId == _this.threadId)&&(identical(other.lastMessageId, _this.lastMessageId) || other.lastMessageId == _this.lastMessageId)&&(identical(other.oldBank, _this.oldBank) || other.oldBank == _this.oldBank)&&(identical(other.oldAccountNumber, _this.oldAccountNumber) || other.oldAccountNumber == _this.oldAccountNumber)&&(identical(other.oldAccountName, _this.oldAccountName) || other.oldAccountName == _this.oldAccountName)&&(identical(other.newBank, _this.newBank) || other.newBank == _this.newBank)&&(identical(other.newAccountNumber, _this.newAccountNumber) || other.newAccountNumber == _this.newAccountNumber)&&(identical(other.newAccountName, _this.newAccountName) || other.newAccountName == _this.newAccountName)&&(identical(other.reason, _this.reason) || other.reason == _this.reason)&&(identical(other.adminId, _this.adminId) || other.adminId == _this.adminId)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as RecipientCorrection;
  return Object.hash(runtimeType,_this.id,_this.kind,_this.itemId,_this.bookingId,_this.ownerId,_this.threadId,_this.lastMessageId,_this.oldBank,_this.oldAccountNumber,_this.oldAccountName,_this.newBank,_this.newAccountNumber,_this.newAccountName,_this.reason,_this.adminId,_this.createdAt);
}

@override
String toString() {
  final _this = this as RecipientCorrection;
  return 'RecipientCorrection(id: ${_this.id}, kind: ${_this.kind}, itemId: ${_this.itemId}, bookingId: ${_this.bookingId}, ownerId: ${_this.ownerId}, threadId: ${_this.threadId}, lastMessageId: ${_this.lastMessageId}, oldBank: ${_this.oldBank}, oldAccountNumber: ${_this.oldAccountNumber}, oldAccountName: ${_this.oldAccountName}, newBank: ${_this.newBank}, newAccountNumber: ${_this.newAccountNumber}, newAccountName: ${_this.newAccountName}, reason: ${_this.reason}, adminId: ${_this.adminId}, createdAt: ${_this.createdAt})';
}


}

/// @nodoc
abstract mixin class $RecipientCorrectionCopyWith<$Res>  {
  factory $RecipientCorrectionCopyWith(RecipientCorrection value, $Res Function(RecipientCorrection) _then) = _$RecipientCorrectionCopyWithImpl;
@useResult
$Res call({
 String id, RecipientKind kind, String itemId, String bookingId, String ownerId, String threadId, String lastMessageId, String? oldBank, String? oldAccountNumber, String? oldAccountName, String newBank, String newAccountNumber, String newAccountName, String reason, String adminId, DateTime createdAt
});




}
/// @nodoc
class _$RecipientCorrectionCopyWithImpl<$Res>
    implements $RecipientCorrectionCopyWith<$Res> {
  _$RecipientCorrectionCopyWithImpl(this._self, this._then);

  final RecipientCorrection _self;
  final $Res Function(RecipientCorrection) _then;

/// Create a copy of RecipientCorrection
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? kind = null,Object? itemId = null,Object? bookingId = null,Object? ownerId = null,Object? threadId = null,Object? lastMessageId = null,Object? oldBank = freezed,Object? oldAccountNumber = freezed,Object? oldAccountName = freezed,Object? newBank = null,Object? newAccountNumber = null,Object? newAccountName = null,Object? reason = null,Object? adminId = null,Object? createdAt = null,}) {
  return _then(RecipientCorrection(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as RecipientKind,itemId: null == itemId ? _self.itemId : itemId // ignore: cast_nullable_to_non_nullable
as String,bookingId: null == bookingId ? _self.bookingId : bookingId // ignore: cast_nullable_to_non_nullable
as String,ownerId: null == ownerId ? _self.ownerId : ownerId // ignore: cast_nullable_to_non_nullable
as String,threadId: null == threadId ? _self.threadId : threadId // ignore: cast_nullable_to_non_nullable
as String,lastMessageId: null == lastMessageId ? _self.lastMessageId : lastMessageId // ignore: cast_nullable_to_non_nullable
as String,oldBank: freezed == oldBank ? _self.oldBank : oldBank // ignore: cast_nullable_to_non_nullable
as String?,oldAccountNumber: freezed == oldAccountNumber ? _self.oldAccountNumber : oldAccountNumber // ignore: cast_nullable_to_non_nullable
as String?,oldAccountName: freezed == oldAccountName ? _self.oldAccountName : oldAccountName // ignore: cast_nullable_to_non_nullable
as String?,newBank: null == newBank ? _self.newBank : newBank // ignore: cast_nullable_to_non_nullable
as String,newAccountNumber: null == newAccountNumber ? _self.newAccountNumber : newAccountNumber // ignore: cast_nullable_to_non_nullable
as String,newAccountName: null == newAccountName ? _self.newAccountName : newAccountName // ignore: cast_nullable_to_non_nullable
as String,reason: null == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as String,adminId: null == adminId ? _self.adminId : adminId // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [RecipientCorrection].
extension RecipientCorrectionPatterns on RecipientCorrection {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _RecipientCorrection value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _RecipientCorrection() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _RecipientCorrection value)  $default,){
final _that = this;
switch (_that) {
case _RecipientCorrection():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _RecipientCorrection value)?  $default,){
final _that = this;
switch (_that) {
case _RecipientCorrection() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  RecipientKind kind,  String itemId,  String bookingId,  String ownerId,  String threadId,  String lastMessageId,  String? oldBank,  String? oldAccountNumber,  String? oldAccountName,  String newBank,  String newAccountNumber,  String newAccountName,  String reason,  String adminId,  DateTime createdAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _RecipientCorrection() when $default != null:
return $default(_that.id,_that.kind,_that.itemId,_that.bookingId,_that.ownerId,_that.threadId,_that.lastMessageId,_that.oldBank,_that.oldAccountNumber,_that.oldAccountName,_that.newBank,_that.newAccountNumber,_that.newAccountName,_that.reason,_that.adminId,_that.createdAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  RecipientKind kind,  String itemId,  String bookingId,  String ownerId,  String threadId,  String lastMessageId,  String? oldBank,  String? oldAccountNumber,  String? oldAccountName,  String newBank,  String newAccountNumber,  String newAccountName,  String reason,  String adminId,  DateTime createdAt)  $default,) {final _that = this;
switch (_that) {
case _RecipientCorrection():
return $default(_that.id,_that.kind,_that.itemId,_that.bookingId,_that.ownerId,_that.threadId,_that.lastMessageId,_that.oldBank,_that.oldAccountNumber,_that.oldAccountName,_that.newBank,_that.newAccountNumber,_that.newAccountName,_that.reason,_that.adminId,_that.createdAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  RecipientKind kind,  String itemId,  String bookingId,  String ownerId,  String threadId,  String lastMessageId,  String? oldBank,  String? oldAccountNumber,  String? oldAccountName,  String newBank,  String newAccountNumber,  String newAccountName,  String reason,  String adminId,  DateTime createdAt)?  $default,) {final _that = this;
switch (_that) {
case _RecipientCorrection() when $default != null:
return $default(_that.id,_that.kind,_that.itemId,_that.bookingId,_that.ownerId,_that.threadId,_that.lastMessageId,_that.oldBank,_that.oldAccountNumber,_that.oldAccountName,_that.newBank,_that.newAccountNumber,_that.newAccountName,_that.reason,_that.adminId,_that.createdAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _RecipientCorrection implements RecipientCorrection {
  const _RecipientCorrection({required this.id, required this.kind, required this.itemId, required this.bookingId, required this.ownerId, required this.threadId, required this.lastMessageId, this.oldBank, this.oldAccountNumber, this.oldAccountName, required this.newBank, required this.newAccountNumber, required this.newAccountName, required this.reason, required this.adminId, required this.createdAt});
  factory _RecipientCorrection.fromJson(Map<String, dynamic> json) => _$RecipientCorrectionFromJson(json);

@override final  String id;
@override final  RecipientKind kind;
@override final  String itemId;
@override final  String bookingId;
@override final  String ownerId;
@override final  String threadId;
@override final  String lastMessageId;
@override final  String? oldBank;
@override final  String? oldAccountNumber;
@override final  String? oldAccountName;
@override final  String newBank;
@override final  String newAccountNumber;
@override final  String newAccountName;
@override final  String reason;
@override final  String adminId;
@override final  DateTime createdAt;

/// Create a copy of RecipientCorrection
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RecipientCorrectionCopyWith<_RecipientCorrection> get copyWith => __$RecipientCorrectionCopyWithImpl<_RecipientCorrection>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$RecipientCorrectionToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _RecipientCorrection&&(identical(other.id, id) || other.id == id)&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.itemId, itemId) || other.itemId == itemId)&&(identical(other.bookingId, bookingId) || other.bookingId == bookingId)&&(identical(other.ownerId, ownerId) || other.ownerId == ownerId)&&(identical(other.threadId, threadId) || other.threadId == threadId)&&(identical(other.lastMessageId, lastMessageId) || other.lastMessageId == lastMessageId)&&(identical(other.oldBank, oldBank) || other.oldBank == oldBank)&&(identical(other.oldAccountNumber, oldAccountNumber) || other.oldAccountNumber == oldAccountNumber)&&(identical(other.oldAccountName, oldAccountName) || other.oldAccountName == oldAccountName)&&(identical(other.newBank, newBank) || other.newBank == newBank)&&(identical(other.newAccountNumber, newAccountNumber) || other.newAccountNumber == newAccountNumber)&&(identical(other.newAccountName, newAccountName) || other.newAccountName == newAccountName)&&(identical(other.reason, reason) || other.reason == reason)&&(identical(other.adminId, adminId) || other.adminId == adminId)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,kind,itemId,bookingId,ownerId,threadId,lastMessageId,oldBank,oldAccountNumber,oldAccountName,newBank,newAccountNumber,newAccountName,reason,adminId,createdAt);
}

@override
String toString() {
    return 'RecipientCorrection(id: $id, kind: $kind, itemId: $itemId, bookingId: $bookingId, ownerId: $ownerId, threadId: $threadId, lastMessageId: $lastMessageId, oldBank: $oldBank, oldAccountNumber: $oldAccountNumber, oldAccountName: $oldAccountName, newBank: $newBank, newAccountNumber: $newAccountNumber, newAccountName: $newAccountName, reason: $reason, adminId: $adminId, createdAt: $createdAt)';
}


}

/// @nodoc
abstract mixin class _$RecipientCorrectionCopyWith<$Res> implements $RecipientCorrectionCopyWith<$Res> {
  factory _$RecipientCorrectionCopyWith(_RecipientCorrection value, $Res Function(_RecipientCorrection) _then) = __$RecipientCorrectionCopyWithImpl;
@override @useResult
$Res call({
 String id, RecipientKind kind, String itemId, String bookingId, String ownerId, String threadId, String lastMessageId, String? oldBank, String? oldAccountNumber, String? oldAccountName, String newBank, String newAccountNumber, String newAccountName, String reason, String adminId, DateTime createdAt
});




}
/// @nodoc
class __$RecipientCorrectionCopyWithImpl<$Res>
    implements _$RecipientCorrectionCopyWith<$Res> {
  __$RecipientCorrectionCopyWithImpl(this._self, this._then);

  final _RecipientCorrection _self;
  final $Res Function(_RecipientCorrection) _then;

/// Create a copy of RecipientCorrection
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? kind = null,Object? itemId = null,Object? bookingId = null,Object? ownerId = null,Object? threadId = null,Object? lastMessageId = null,Object? oldBank = freezed,Object? oldAccountNumber = freezed,Object? oldAccountName = freezed,Object? newBank = null,Object? newAccountNumber = null,Object? newAccountName = null,Object? reason = null,Object? adminId = null,Object? createdAt = null,}) {
  return _then(_RecipientCorrection(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as RecipientKind,itemId: null == itemId ? _self.itemId : itemId // ignore: cast_nullable_to_non_nullable
as String,bookingId: null == bookingId ? _self.bookingId : bookingId // ignore: cast_nullable_to_non_nullable
as String,ownerId: null == ownerId ? _self.ownerId : ownerId // ignore: cast_nullable_to_non_nullable
as String,threadId: null == threadId ? _self.threadId : threadId // ignore: cast_nullable_to_non_nullable
as String,lastMessageId: null == lastMessageId ? _self.lastMessageId : lastMessageId // ignore: cast_nullable_to_non_nullable
as String,oldBank: freezed == oldBank ? _self.oldBank : oldBank // ignore: cast_nullable_to_non_nullable
as String?,oldAccountNumber: freezed == oldAccountNumber ? _self.oldAccountNumber : oldAccountNumber // ignore: cast_nullable_to_non_nullable
as String?,oldAccountName: freezed == oldAccountName ? _self.oldAccountName : oldAccountName // ignore: cast_nullable_to_non_nullable
as String?,newBank: null == newBank ? _self.newBank : newBank // ignore: cast_nullable_to_non_nullable
as String,newAccountNumber: null == newAccountNumber ? _self.newAccountNumber : newAccountNumber // ignore: cast_nullable_to_non_nullable
as String,newAccountName: null == newAccountName ? _self.newAccountName : newAccountName // ignore: cast_nullable_to_non_nullable
as String,reason: null == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as String,adminId: null == adminId ? _self.adminId : adminId // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}

// dart format on
