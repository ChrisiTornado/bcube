// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'user.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$User {

 int get id; String get email; UserRole get role; String? get firstName; String? get lastName; String? get phone;/// `LOCAL` or `GOOGLE`; Google accounts keep the name and email Google provided.
 String? get authProvider;/// False: the current terms (and the age) still have to be accepted; null = not known.
 bool? get termsAccepted; BillingAddress? get billingAddress;/// The reminder email before a booking.
 bool get bookingReminders;
/// Create a copy of User
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$UserCopyWith<User> get copyWith => _$UserCopyWithImpl<User>(this as User, _$identity);

  /// Serializes this User to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as User;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is User&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.email, _this.email) || other.email == _this.email)&&(identical(other.role, _this.role) || other.role == _this.role)&&(identical(other.firstName, _this.firstName) || other.firstName == _this.firstName)&&(identical(other.lastName, _this.lastName) || other.lastName == _this.lastName)&&(identical(other.phone, _this.phone) || other.phone == _this.phone)&&(identical(other.authProvider, _this.authProvider) || other.authProvider == _this.authProvider)&&(identical(other.termsAccepted, _this.termsAccepted) || other.termsAccepted == _this.termsAccepted)&&(identical(other.billingAddress, _this.billingAddress) || other.billingAddress == _this.billingAddress)&&(identical(other.bookingReminders, _this.bookingReminders) || other.bookingReminders == _this.bookingReminders));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as User;
  return Object.hash(runtimeType,_this.id,_this.email,_this.role,_this.firstName,_this.lastName,_this.phone,_this.authProvider,_this.termsAccepted,_this.billingAddress,_this.bookingReminders);
}

@override
String toString() {
  final _this = this as User;
  return 'User(id: ${_this.id}, email: ${_this.email}, role: ${_this.role}, firstName: ${_this.firstName}, lastName: ${_this.lastName}, phone: ${_this.phone}, authProvider: ${_this.authProvider}, termsAccepted: ${_this.termsAccepted}, billingAddress: ${_this.billingAddress}, bookingReminders: ${_this.bookingReminders})';
}


}

/// @nodoc
abstract mixin class $UserCopyWith<$Res>  {
  factory $UserCopyWith(User value, $Res Function(User) _then) = _$UserCopyWithImpl;
@useResult
$Res call({
 int id, String email, UserRole role, String? firstName, String? lastName, String? phone, String? authProvider, bool? termsAccepted, BillingAddress? billingAddress, bool bookingReminders
});


$BillingAddressCopyWith<$Res>? get billingAddress;

}
/// @nodoc
class _$UserCopyWithImpl<$Res>
    implements $UserCopyWith<$Res> {
  _$UserCopyWithImpl(this._self, this._then);

  final User _self;
  final $Res Function(User) _then;

/// Create a copy of User
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? email = null,Object? role = null,Object? firstName = freezed,Object? lastName = freezed,Object? phone = freezed,Object? authProvider = freezed,Object? termsAccepted = freezed,Object? billingAddress = freezed,Object? bookingReminders = null,}) {
  return _then(User(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int,email: null == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String,role: null == role ? _self.role : role // ignore: cast_nullable_to_non_nullable
as UserRole,firstName: freezed == firstName ? _self.firstName : firstName // ignore: cast_nullable_to_non_nullable
as String?,lastName: freezed == lastName ? _self.lastName : lastName // ignore: cast_nullable_to_non_nullable
as String?,phone: freezed == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as String?,authProvider: freezed == authProvider ? _self.authProvider : authProvider // ignore: cast_nullable_to_non_nullable
as String?,termsAccepted: freezed == termsAccepted ? _self.termsAccepted : termsAccepted // ignore: cast_nullable_to_non_nullable
as bool?,billingAddress: freezed == billingAddress ? _self.billingAddress : billingAddress // ignore: cast_nullable_to_non_nullable
as BillingAddress?,bookingReminders: null == bookingReminders ? _self.bookingReminders : bookingReminders // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}
/// Create a copy of User
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BillingAddressCopyWith<$Res>? get billingAddress {
    if (_self.billingAddress == null) {
    return null;
  }

  return $BillingAddressCopyWith<$Res>(_self.billingAddress!, (value) {
    return _then(_self.copyWith(billingAddress: value));
  });
}
}


/// Adds pattern-matching-related methods to [User].
extension UserPatterns on User {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _User value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _User() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _User value)  $default,){
final _that = this;
switch (_that) {
case _User():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _User value)?  $default,){
final _that = this;
switch (_that) {
case _User() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int id,  String email,  UserRole role,  String? firstName,  String? lastName,  String? phone,  String? authProvider,  bool? termsAccepted,  BillingAddress? billingAddress,  bool bookingReminders)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _User() when $default != null:
return $default(_that.id,_that.email,_that.role,_that.firstName,_that.lastName,_that.phone,_that.authProvider,_that.termsAccepted,_that.billingAddress,_that.bookingReminders);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int id,  String email,  UserRole role,  String? firstName,  String? lastName,  String? phone,  String? authProvider,  bool? termsAccepted,  BillingAddress? billingAddress,  bool bookingReminders)  $default,) {final _that = this;
switch (_that) {
case _User():
return $default(_that.id,_that.email,_that.role,_that.firstName,_that.lastName,_that.phone,_that.authProvider,_that.termsAccepted,_that.billingAddress,_that.bookingReminders);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int id,  String email,  UserRole role,  String? firstName,  String? lastName,  String? phone,  String? authProvider,  bool? termsAccepted,  BillingAddress? billingAddress,  bool bookingReminders)?  $default,) {final _that = this;
switch (_that) {
case _User() when $default != null:
return $default(_that.id,_that.email,_that.role,_that.firstName,_that.lastName,_that.phone,_that.authProvider,_that.termsAccepted,_that.billingAddress,_that.bookingReminders);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _User extends User {
  const _User({required this.id, required this.email, required this.role, this.firstName, this.lastName, this.phone, this.authProvider, this.termsAccepted, this.billingAddress, this.bookingReminders = true}): super._();
  factory _User.fromJson(Map<String, dynamic> json) => _$UserFromJson(json);

@override final  int id;
@override final  String email;
@override final  UserRole role;
@override final  String? firstName;
@override final  String? lastName;
@override final  String? phone;
/// `LOCAL` or `GOOGLE`; Google accounts keep the name and email Google provided.
@override final  String? authProvider;
/// False: the current terms (and the age) still have to be accepted; null = not known.
@override final  bool? termsAccepted;
@override final  BillingAddress? billingAddress;
/// The reminder email before a booking.
@override@JsonKey() final  bool bookingReminders;

/// Create a copy of User
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$UserCopyWith<_User> get copyWith => __$UserCopyWithImpl<_User>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$UserToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _User&&(identical(other.id, id) || other.id == id)&&(identical(other.email, email) || other.email == email)&&(identical(other.role, role) || other.role == role)&&(identical(other.firstName, firstName) || other.firstName == firstName)&&(identical(other.lastName, lastName) || other.lastName == lastName)&&(identical(other.phone, phone) || other.phone == phone)&&(identical(other.authProvider, authProvider) || other.authProvider == authProvider)&&(identical(other.termsAccepted, termsAccepted) || other.termsAccepted == termsAccepted)&&(identical(other.billingAddress, billingAddress) || other.billingAddress == billingAddress)&&(identical(other.bookingReminders, bookingReminders) || other.bookingReminders == bookingReminders));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,email,role,firstName,lastName,phone,authProvider,termsAccepted,billingAddress,bookingReminders);
}

@override
String toString() {
    return 'User(id: $id, email: $email, role: $role, firstName: $firstName, lastName: $lastName, phone: $phone, authProvider: $authProvider, termsAccepted: $termsAccepted, billingAddress: $billingAddress, bookingReminders: $bookingReminders)';
}


}

/// @nodoc
abstract mixin class _$UserCopyWith<$Res> implements $UserCopyWith<$Res> {
  factory _$UserCopyWith(_User value, $Res Function(_User) _then) = __$UserCopyWithImpl;
@override @useResult
$Res call({
 int id, String email, UserRole role, String? firstName, String? lastName, String? phone, String? authProvider, bool? termsAccepted, BillingAddress? billingAddress, bool bookingReminders
});


@override $BillingAddressCopyWith<$Res>? get billingAddress;

}
/// @nodoc
class __$UserCopyWithImpl<$Res>
    implements _$UserCopyWith<$Res> {
  __$UserCopyWithImpl(this._self, this._then);

  final _User _self;
  final $Res Function(_User) _then;

/// Create a copy of User
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? email = null,Object? role = null,Object? firstName = freezed,Object? lastName = freezed,Object? phone = freezed,Object? authProvider = freezed,Object? termsAccepted = freezed,Object? billingAddress = freezed,Object? bookingReminders = null,}) {
  return _then(_User(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int,email: null == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String,role: null == role ? _self.role : role // ignore: cast_nullable_to_non_nullable
as UserRole,firstName: freezed == firstName ? _self.firstName : firstName // ignore: cast_nullable_to_non_nullable
as String?,lastName: freezed == lastName ? _self.lastName : lastName // ignore: cast_nullable_to_non_nullable
as String?,phone: freezed == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as String?,authProvider: freezed == authProvider ? _self.authProvider : authProvider // ignore: cast_nullable_to_non_nullable
as String?,termsAccepted: freezed == termsAccepted ? _self.termsAccepted : termsAccepted // ignore: cast_nullable_to_non_nullable
as bool?,billingAddress: freezed == billingAddress ? _self.billingAddress : billingAddress // ignore: cast_nullable_to_non_nullable
as BillingAddress?,bookingReminders: null == bookingReminders ? _self.bookingReminders : bookingReminders // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

/// Create a copy of User
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BillingAddressCopyWith<$Res>? get billingAddress {
    if (_self.billingAddress == null) {
    return null;
  }

  return $BillingAddressCopyWith<$Res>(_self.billingAddress!, (value) {
    return _then(_self.copyWith(billingAddress: value));
  });
}
}


/// @nodoc
mixin _$BillingAddress {

 String? get company; String? get vatId; String? get street; String? get plz; String? get city; String? get country;
/// Create a copy of BillingAddress
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BillingAddressCopyWith<BillingAddress> get copyWith => _$BillingAddressCopyWithImpl<BillingAddress>(this as BillingAddress, _$identity);

  /// Serializes this BillingAddress to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as BillingAddress;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BillingAddress&&(identical(other.company, _this.company) || other.company == _this.company)&&(identical(other.vatId, _this.vatId) || other.vatId == _this.vatId)&&(identical(other.street, _this.street) || other.street == _this.street)&&(identical(other.plz, _this.plz) || other.plz == _this.plz)&&(identical(other.city, _this.city) || other.city == _this.city)&&(identical(other.country, _this.country) || other.country == _this.country));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as BillingAddress;
  return Object.hash(runtimeType,_this.company,_this.vatId,_this.street,_this.plz,_this.city,_this.country);
}

@override
String toString() {
  final _this = this as BillingAddress;
  return 'BillingAddress(company: ${_this.company}, vatId: ${_this.vatId}, street: ${_this.street}, plz: ${_this.plz}, city: ${_this.city}, country: ${_this.country})';
}


}

/// @nodoc
abstract mixin class $BillingAddressCopyWith<$Res>  {
  factory $BillingAddressCopyWith(BillingAddress value, $Res Function(BillingAddress) _then) = _$BillingAddressCopyWithImpl;
@useResult
$Res call({
 String? company, String? vatId, String? street, String? plz, String? city, String? country
});




}
/// @nodoc
class _$BillingAddressCopyWithImpl<$Res>
    implements $BillingAddressCopyWith<$Res> {
  _$BillingAddressCopyWithImpl(this._self, this._then);

  final BillingAddress _self;
  final $Res Function(BillingAddress) _then;

/// Create a copy of BillingAddress
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? company = freezed,Object? vatId = freezed,Object? street = freezed,Object? plz = freezed,Object? city = freezed,Object? country = freezed,}) {
  return _then(BillingAddress(
company: freezed == company ? _self.company : company // ignore: cast_nullable_to_non_nullable
as String?,vatId: freezed == vatId ? _self.vatId : vatId // ignore: cast_nullable_to_non_nullable
as String?,street: freezed == street ? _self.street : street // ignore: cast_nullable_to_non_nullable
as String?,plz: freezed == plz ? _self.plz : plz // ignore: cast_nullable_to_non_nullable
as String?,city: freezed == city ? _self.city : city // ignore: cast_nullable_to_non_nullable
as String?,country: freezed == country ? _self.country : country // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [BillingAddress].
extension BillingAddressPatterns on BillingAddress {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _BillingAddress value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _BillingAddress() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _BillingAddress value)  $default,){
final _that = this;
switch (_that) {
case _BillingAddress():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _BillingAddress value)?  $default,){
final _that = this;
switch (_that) {
case _BillingAddress() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String? company,  String? vatId,  String? street,  String? plz,  String? city,  String? country)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _BillingAddress() when $default != null:
return $default(_that.company,_that.vatId,_that.street,_that.plz,_that.city,_that.country);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String? company,  String? vatId,  String? street,  String? plz,  String? city,  String? country)  $default,) {final _that = this;
switch (_that) {
case _BillingAddress():
return $default(_that.company,_that.vatId,_that.street,_that.plz,_that.city,_that.country);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String? company,  String? vatId,  String? street,  String? plz,  String? city,  String? country)?  $default,) {final _that = this;
switch (_that) {
case _BillingAddress() when $default != null:
return $default(_that.company,_that.vatId,_that.street,_that.plz,_that.city,_that.country);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _BillingAddress extends BillingAddress {
  const _BillingAddress({this.company, this.vatId, this.street, this.plz, this.city, this.country}): super._();
  factory _BillingAddress.fromJson(Map<String, dynamic> json) => _$BillingAddressFromJson(json);

@override final  String? company;
@override final  String? vatId;
@override final  String? street;
@override final  String? plz;
@override final  String? city;
@override final  String? country;

/// Create a copy of BillingAddress
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BillingAddressCopyWith<_BillingAddress> get copyWith => __$BillingAddressCopyWithImpl<_BillingAddress>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$BillingAddressToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _BillingAddress&&(identical(other.company, company) || other.company == company)&&(identical(other.vatId, vatId) || other.vatId == vatId)&&(identical(other.street, street) || other.street == street)&&(identical(other.plz, plz) || other.plz == plz)&&(identical(other.city, city) || other.city == city)&&(identical(other.country, country) || other.country == country));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,company,vatId,street,plz,city,country);
}

@override
String toString() {
    return 'BillingAddress(company: $company, vatId: $vatId, street: $street, plz: $plz, city: $city, country: $country)';
}


}

/// @nodoc
abstract mixin class _$BillingAddressCopyWith<$Res> implements $BillingAddressCopyWith<$Res> {
  factory _$BillingAddressCopyWith(_BillingAddress value, $Res Function(_BillingAddress) _then) = __$BillingAddressCopyWithImpl;
@override @useResult
$Res call({
 String? company, String? vatId, String? street, String? plz, String? city, String? country
});




}
/// @nodoc
class __$BillingAddressCopyWithImpl<$Res>
    implements _$BillingAddressCopyWith<$Res> {
  __$BillingAddressCopyWithImpl(this._self, this._then);

  final _BillingAddress _self;
  final $Res Function(_BillingAddress) _then;

/// Create a copy of BillingAddress
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? company = freezed,Object? vatId = freezed,Object? street = freezed,Object? plz = freezed,Object? city = freezed,Object? country = freezed,}) {
  return _then(_BillingAddress(
company: freezed == company ? _self.company : company // ignore: cast_nullable_to_non_nullable
as String?,vatId: freezed == vatId ? _self.vatId : vatId // ignore: cast_nullable_to_non_nullable
as String?,street: freezed == street ? _self.street : street // ignore: cast_nullable_to_non_nullable
as String?,plz: freezed == plz ? _self.plz : plz // ignore: cast_nullable_to_non_nullable
as String?,city: freezed == city ? _self.city : city // ignore: cast_nullable_to_non_nullable
as String?,country: freezed == country ? _self.country : country // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
