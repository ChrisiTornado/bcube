// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'studio.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$Studio {

 int get id; String get name; String get description; String get street; int get plz; String get city; String get country; int? get smartlockId; double? get latitude; double? get longitude; bool get isActive; int? get hourlyRateCents;/// Relative to the API base URL, e.g. `/api/studios/1/images/0?size=thumb&v=...`.
 String? get thumbnailUrl; List<String> get imageUrls;/// People; null = not given.
 int? get capacity; int? get sizeSqm; String? get houseRules;/// Only in the details (a list has none); null there too when none is listed.
 List<EquipmentItem>? get equipment;/// Only for admins (customers get it on a confirmed booking).
 String? get accessInstructions;
/// Create a copy of Studio
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$StudioCopyWith<Studio> get copyWith => _$StudioCopyWithImpl<Studio>(this as Studio, _$identity);

  /// Serializes this Studio to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as Studio;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Studio&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.description, _this.description) || other.description == _this.description)&&(identical(other.street, _this.street) || other.street == _this.street)&&(identical(other.plz, _this.plz) || other.plz == _this.plz)&&(identical(other.city, _this.city) || other.city == _this.city)&&(identical(other.country, _this.country) || other.country == _this.country)&&(identical(other.smartlockId, _this.smartlockId) || other.smartlockId == _this.smartlockId)&&(identical(other.latitude, _this.latitude) || other.latitude == _this.latitude)&&(identical(other.longitude, _this.longitude) || other.longitude == _this.longitude)&&(identical(other.isActive, _this.isActive) || other.isActive == _this.isActive)&&(identical(other.hourlyRateCents, _this.hourlyRateCents) || other.hourlyRateCents == _this.hourlyRateCents)&&(identical(other.thumbnailUrl, _this.thumbnailUrl) || other.thumbnailUrl == _this.thumbnailUrl)&&const DeepCollectionEquality().equals(other.imageUrls, _this.imageUrls)&&(identical(other.capacity, _this.capacity) || other.capacity == _this.capacity)&&(identical(other.sizeSqm, _this.sizeSqm) || other.sizeSqm == _this.sizeSqm)&&(identical(other.houseRules, _this.houseRules) || other.houseRules == _this.houseRules)&&const DeepCollectionEquality().equals(other.equipment, _this.equipment)&&(identical(other.accessInstructions, _this.accessInstructions) || other.accessInstructions == _this.accessInstructions));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as Studio;
  return Object.hashAll([runtimeType,_this.id,_this.name,_this.description,_this.street,_this.plz,_this.city,_this.country,_this.smartlockId,_this.latitude,_this.longitude,_this.isActive,_this.hourlyRateCents,_this.thumbnailUrl,const DeepCollectionEquality().hash(_this.imageUrls),_this.capacity,_this.sizeSqm,_this.houseRules,const DeepCollectionEquality().hash(_this.equipment),_this.accessInstructions]);
}

@override
String toString() {
  final _this = this as Studio;
  return 'Studio(id: ${_this.id}, name: ${_this.name}, description: ${_this.description}, street: ${_this.street}, plz: ${_this.plz}, city: ${_this.city}, country: ${_this.country}, smartlockId: ${_this.smartlockId}, latitude: ${_this.latitude}, longitude: ${_this.longitude}, isActive: ${_this.isActive}, hourlyRateCents: ${_this.hourlyRateCents}, thumbnailUrl: ${_this.thumbnailUrl}, imageUrls: ${_this.imageUrls}, capacity: ${_this.capacity}, sizeSqm: ${_this.sizeSqm}, houseRules: ${_this.houseRules}, equipment: ${_this.equipment}, accessInstructions: ${_this.accessInstructions})';
}


}

/// @nodoc
abstract mixin class $StudioCopyWith<$Res>  {
  factory $StudioCopyWith(Studio value, $Res Function(Studio) _then) = _$StudioCopyWithImpl;
@useResult
$Res call({
 int id, String name, String description, String street, int plz, String city, String country, int? smartlockId, double? latitude, double? longitude, bool isActive, int? hourlyRateCents, String? thumbnailUrl, List<String> imageUrls, int? capacity, int? sizeSqm, String? houseRules, List<EquipmentItem>? equipment, String? accessInstructions
});




}
/// @nodoc
class _$StudioCopyWithImpl<$Res>
    implements $StudioCopyWith<$Res> {
  _$StudioCopyWithImpl(this._self, this._then);

  final Studio _self;
  final $Res Function(Studio) _then;

/// Create a copy of Studio
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? description = null,Object? street = null,Object? plz = null,Object? city = null,Object? country = null,Object? smartlockId = freezed,Object? latitude = freezed,Object? longitude = freezed,Object? isActive = null,Object? hourlyRateCents = freezed,Object? thumbnailUrl = freezed,Object? imageUrls = null,Object? capacity = freezed,Object? sizeSqm = freezed,Object? houseRules = freezed,Object? equipment = freezed,Object? accessInstructions = freezed,}) {
  return _then(Studio(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,street: null == street ? _self.street : street // ignore: cast_nullable_to_non_nullable
as String,plz: null == plz ? _self.plz : plz // ignore: cast_nullable_to_non_nullable
as int,city: null == city ? _self.city : city // ignore: cast_nullable_to_non_nullable
as String,country: null == country ? _self.country : country // ignore: cast_nullable_to_non_nullable
as String,smartlockId: freezed == smartlockId ? _self.smartlockId : smartlockId // ignore: cast_nullable_to_non_nullable
as int?,latitude: freezed == latitude ? _self.latitude : latitude // ignore: cast_nullable_to_non_nullable
as double?,longitude: freezed == longitude ? _self.longitude : longitude // ignore: cast_nullable_to_non_nullable
as double?,isActive: null == isActive ? _self.isActive : isActive // ignore: cast_nullable_to_non_nullable
as bool,hourlyRateCents: freezed == hourlyRateCents ? _self.hourlyRateCents : hourlyRateCents // ignore: cast_nullable_to_non_nullable
as int?,thumbnailUrl: freezed == thumbnailUrl ? _self.thumbnailUrl : thumbnailUrl // ignore: cast_nullable_to_non_nullable
as String?,imageUrls: null == imageUrls ? _self.imageUrls : imageUrls // ignore: cast_nullable_to_non_nullable
as List<String>,capacity: freezed == capacity ? _self.capacity : capacity // ignore: cast_nullable_to_non_nullable
as int?,sizeSqm: freezed == sizeSqm ? _self.sizeSqm : sizeSqm // ignore: cast_nullable_to_non_nullable
as int?,houseRules: freezed == houseRules ? _self.houseRules : houseRules // ignore: cast_nullable_to_non_nullable
as String?,equipment: freezed == equipment ? _self.equipment : equipment // ignore: cast_nullable_to_non_nullable
as List<EquipmentItem>?,accessInstructions: freezed == accessInstructions ? _self.accessInstructions : accessInstructions // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [Studio].
extension StudioPatterns on Studio {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Studio value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Studio() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Studio value)  $default,){
final _that = this;
switch (_that) {
case _Studio():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Studio value)?  $default,){
final _that = this;
switch (_that) {
case _Studio() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int id,  String name,  String description,  String street,  int plz,  String city,  String country,  int? smartlockId,  double? latitude,  double? longitude,  bool isActive,  int? hourlyRateCents,  String? thumbnailUrl,  List<String> imageUrls,  int? capacity,  int? sizeSqm,  String? houseRules,  List<EquipmentItem>? equipment,  String? accessInstructions)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Studio() when $default != null:
return $default(_that.id,_that.name,_that.description,_that.street,_that.plz,_that.city,_that.country,_that.smartlockId,_that.latitude,_that.longitude,_that.isActive,_that.hourlyRateCents,_that.thumbnailUrl,_that.imageUrls,_that.capacity,_that.sizeSqm,_that.houseRules,_that.equipment,_that.accessInstructions);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int id,  String name,  String description,  String street,  int plz,  String city,  String country,  int? smartlockId,  double? latitude,  double? longitude,  bool isActive,  int? hourlyRateCents,  String? thumbnailUrl,  List<String> imageUrls,  int? capacity,  int? sizeSqm,  String? houseRules,  List<EquipmentItem>? equipment,  String? accessInstructions)  $default,) {final _that = this;
switch (_that) {
case _Studio():
return $default(_that.id,_that.name,_that.description,_that.street,_that.plz,_that.city,_that.country,_that.smartlockId,_that.latitude,_that.longitude,_that.isActive,_that.hourlyRateCents,_that.thumbnailUrl,_that.imageUrls,_that.capacity,_that.sizeSqm,_that.houseRules,_that.equipment,_that.accessInstructions);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int id,  String name,  String description,  String street,  int plz,  String city,  String country,  int? smartlockId,  double? latitude,  double? longitude,  bool isActive,  int? hourlyRateCents,  String? thumbnailUrl,  List<String> imageUrls,  int? capacity,  int? sizeSqm,  String? houseRules,  List<EquipmentItem>? equipment,  String? accessInstructions)?  $default,) {final _that = this;
switch (_that) {
case _Studio() when $default != null:
return $default(_that.id,_that.name,_that.description,_that.street,_that.plz,_that.city,_that.country,_that.smartlockId,_that.latitude,_that.longitude,_that.isActive,_that.hourlyRateCents,_that.thumbnailUrl,_that.imageUrls,_that.capacity,_that.sizeSqm,_that.houseRules,_that.equipment,_that.accessInstructions);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Studio extends Studio {
  const _Studio({required this.id, required this.name, this.description = '', this.street = '', this.plz = 0, this.city = '', this.country = '', this.smartlockId, this.latitude, this.longitude, this.isActive = true, this.hourlyRateCents, this.thumbnailUrl,  List<String> imageUrls = const [], this.capacity, this.sizeSqm, this.houseRules,  List<EquipmentItem>? equipment, this.accessInstructions}): _imageUrls = imageUrls,_equipment = equipment,super._();
  factory _Studio.fromJson(Map<String, dynamic> json) => _$StudioFromJson(json);

@override final  int id;
@override final  String name;
@override@JsonKey() final  String description;
@override@JsonKey() final  String street;
@override@JsonKey() final  int plz;
@override@JsonKey() final  String city;
@override@JsonKey() final  String country;
@override final  int? smartlockId;
@override final  double? latitude;
@override final  double? longitude;
@override@JsonKey() final  bool isActive;
@override final  int? hourlyRateCents;
/// Relative to the API base URL, e.g. `/api/studios/1/images/0?size=thumb&v=...`.
@override final  String? thumbnailUrl;
 final  List<String> _imageUrls;
@override@JsonKey() List<String> get imageUrls {
  if (_imageUrls is EqualUnmodifiableListView) return _imageUrls;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_imageUrls);
}

/// People; null = not given.
@override final  int? capacity;
@override final  int? sizeSqm;
@override final  String? houseRules;
/// Only in the details (a list has none); null there too when none is listed.
 final  List<EquipmentItem>? _equipment;
/// Only in the details (a list has none); null there too when none is listed.
@override List<EquipmentItem>? get equipment {
  final value = _equipment;
  if (value == null) return null;
  if (_equipment is EqualUnmodifiableListView) return _equipment;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}

/// Only for admins (customers get it on a confirmed booking).
@override final  String? accessInstructions;

/// Create a copy of Studio
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$StudioCopyWith<_Studio> get copyWith => __$StudioCopyWithImpl<_Studio>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$StudioToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Studio&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.description, description) || other.description == description)&&(identical(other.street, street) || other.street == street)&&(identical(other.plz, plz) || other.plz == plz)&&(identical(other.city, city) || other.city == city)&&(identical(other.country, country) || other.country == country)&&(identical(other.smartlockId, smartlockId) || other.smartlockId == smartlockId)&&(identical(other.latitude, latitude) || other.latitude == latitude)&&(identical(other.longitude, longitude) || other.longitude == longitude)&&(identical(other.isActive, isActive) || other.isActive == isActive)&&(identical(other.hourlyRateCents, hourlyRateCents) || other.hourlyRateCents == hourlyRateCents)&&(identical(other.thumbnailUrl, thumbnailUrl) || other.thumbnailUrl == thumbnailUrl)&&const DeepCollectionEquality().equals(other.imageUrls, _imageUrls)&&(identical(other.capacity, capacity) || other.capacity == capacity)&&(identical(other.sizeSqm, sizeSqm) || other.sizeSqm == sizeSqm)&&(identical(other.houseRules, houseRules) || other.houseRules == houseRules)&&const DeepCollectionEquality().equals(other.equipment, _equipment)&&(identical(other.accessInstructions, accessInstructions) || other.accessInstructions == accessInstructions));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hashAll([runtimeType,id,name,description,street,plz,city,country,smartlockId,latitude,longitude,isActive,hourlyRateCents,thumbnailUrl,const DeepCollectionEquality().hash(_imageUrls),capacity,sizeSqm,houseRules,const DeepCollectionEquality().hash(_equipment),accessInstructions]);
}

@override
String toString() {
    return 'Studio(id: $id, name: $name, description: $description, street: $street, plz: $plz, city: $city, country: $country, smartlockId: $smartlockId, latitude: $latitude, longitude: $longitude, isActive: $isActive, hourlyRateCents: $hourlyRateCents, thumbnailUrl: $thumbnailUrl, imageUrls: $imageUrls, capacity: $capacity, sizeSqm: $sizeSqm, houseRules: $houseRules, equipment: $equipment, accessInstructions: $accessInstructions)';
}


}

/// @nodoc
abstract mixin class _$StudioCopyWith<$Res> implements $StudioCopyWith<$Res> {
  factory _$StudioCopyWith(_Studio value, $Res Function(_Studio) _then) = __$StudioCopyWithImpl;
@override @useResult
$Res call({
 int id, String name, String description, String street, int plz, String city, String country, int? smartlockId, double? latitude, double? longitude, bool isActive, int? hourlyRateCents, String? thumbnailUrl, List<String> imageUrls, int? capacity, int? sizeSqm, String? houseRules, List<EquipmentItem>? equipment, String? accessInstructions
});




}
/// @nodoc
class __$StudioCopyWithImpl<$Res>
    implements _$StudioCopyWith<$Res> {
  __$StudioCopyWithImpl(this._self, this._then);

  final _Studio _self;
  final $Res Function(_Studio) _then;

/// Create a copy of Studio
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? description = null,Object? street = null,Object? plz = null,Object? city = null,Object? country = null,Object? smartlockId = freezed,Object? latitude = freezed,Object? longitude = freezed,Object? isActive = null,Object? hourlyRateCents = freezed,Object? thumbnailUrl = freezed,Object? imageUrls = null,Object? capacity = freezed,Object? sizeSqm = freezed,Object? houseRules = freezed,Object? equipment = freezed,Object? accessInstructions = freezed,}) {
  return _then(_Studio(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,street: null == street ? _self.street : street // ignore: cast_nullable_to_non_nullable
as String,plz: null == plz ? _self.plz : plz // ignore: cast_nullable_to_non_nullable
as int,city: null == city ? _self.city : city // ignore: cast_nullable_to_non_nullable
as String,country: null == country ? _self.country : country // ignore: cast_nullable_to_non_nullable
as String,smartlockId: freezed == smartlockId ? _self.smartlockId : smartlockId // ignore: cast_nullable_to_non_nullable
as int?,latitude: freezed == latitude ? _self.latitude : latitude // ignore: cast_nullable_to_non_nullable
as double?,longitude: freezed == longitude ? _self.longitude : longitude // ignore: cast_nullable_to_non_nullable
as double?,isActive: null == isActive ? _self.isActive : isActive // ignore: cast_nullable_to_non_nullable
as bool,hourlyRateCents: freezed == hourlyRateCents ? _self.hourlyRateCents : hourlyRateCents // ignore: cast_nullable_to_non_nullable
as int?,thumbnailUrl: freezed == thumbnailUrl ? _self.thumbnailUrl : thumbnailUrl // ignore: cast_nullable_to_non_nullable
as String?,imageUrls: null == imageUrls ? _self._imageUrls : imageUrls // ignore: cast_nullable_to_non_nullable
as List<String>,capacity: freezed == capacity ? _self.capacity : capacity // ignore: cast_nullable_to_non_nullable
as int?,sizeSqm: freezed == sizeSqm ? _self.sizeSqm : sizeSqm // ignore: cast_nullable_to_non_nullable
as int?,houseRules: freezed == houseRules ? _self.houseRules : houseRules // ignore: cast_nullable_to_non_nullable
as String?,equipment: freezed == equipment ? _self._equipment : equipment // ignore: cast_nullable_to_non_nullable
as List<EquipmentItem>?,accessInstructions: freezed == accessInstructions ? _self.accessInstructions : accessInstructions // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$EquipmentItem {

 String get category; String get name;
/// Create a copy of EquipmentItem
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$EquipmentItemCopyWith<EquipmentItem> get copyWith => _$EquipmentItemCopyWithImpl<EquipmentItem>(this as EquipmentItem, _$identity);

  /// Serializes this EquipmentItem to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as EquipmentItem;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is EquipmentItem&&(identical(other.category, _this.category) || other.category == _this.category)&&(identical(other.name, _this.name) || other.name == _this.name));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as EquipmentItem;
  return Object.hash(runtimeType,_this.category,_this.name);
}

@override
String toString() {
  final _this = this as EquipmentItem;
  return 'EquipmentItem(category: ${_this.category}, name: ${_this.name})';
}


}

/// @nodoc
abstract mixin class $EquipmentItemCopyWith<$Res>  {
  factory $EquipmentItemCopyWith(EquipmentItem value, $Res Function(EquipmentItem) _then) = _$EquipmentItemCopyWithImpl;
@useResult
$Res call({
 String category, String name
});




}
/// @nodoc
class _$EquipmentItemCopyWithImpl<$Res>
    implements $EquipmentItemCopyWith<$Res> {
  _$EquipmentItemCopyWithImpl(this._self, this._then);

  final EquipmentItem _self;
  final $Res Function(EquipmentItem) _then;

/// Create a copy of EquipmentItem
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? category = null,Object? name = null,}) {
  return _then(EquipmentItem(
category: null == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [EquipmentItem].
extension EquipmentItemPatterns on EquipmentItem {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _EquipmentItem value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _EquipmentItem() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _EquipmentItem value)  $default,){
final _that = this;
switch (_that) {
case _EquipmentItem():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _EquipmentItem value)?  $default,){
final _that = this;
switch (_that) {
case _EquipmentItem() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String category,  String name)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _EquipmentItem() when $default != null:
return $default(_that.category,_that.name);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String category,  String name)  $default,) {final _that = this;
switch (_that) {
case _EquipmentItem():
return $default(_that.category,_that.name);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String category,  String name)?  $default,) {final _that = this;
switch (_that) {
case _EquipmentItem() when $default != null:
return $default(_that.category,_that.name);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _EquipmentItem implements EquipmentItem {
  const _EquipmentItem({required this.category, required this.name});
  factory _EquipmentItem.fromJson(Map<String, dynamic> json) => _$EquipmentItemFromJson(json);

@override final  String category;
@override final  String name;

/// Create a copy of EquipmentItem
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$EquipmentItemCopyWith<_EquipmentItem> get copyWith => __$EquipmentItemCopyWithImpl<_EquipmentItem>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$EquipmentItemToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _EquipmentItem&&(identical(other.category, category) || other.category == category)&&(identical(other.name, name) || other.name == name));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,category,name);
}

@override
String toString() {
    return 'EquipmentItem(category: $category, name: $name)';
}


}

/// @nodoc
abstract mixin class _$EquipmentItemCopyWith<$Res> implements $EquipmentItemCopyWith<$Res> {
  factory _$EquipmentItemCopyWith(_EquipmentItem value, $Res Function(_EquipmentItem) _then) = __$EquipmentItemCopyWithImpl;
@override @useResult
$Res call({
 String category, String name
});




}
/// @nodoc
class __$EquipmentItemCopyWithImpl<$Res>
    implements _$EquipmentItemCopyWith<$Res> {
  __$EquipmentItemCopyWithImpl(this._self, this._then);

  final _EquipmentItem _self;
  final $Res Function(_EquipmentItem) _then;

/// Create a copy of EquipmentItem
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? category = null,Object? name = null,}) {
  return _then(_EquipmentItem(
category: null == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
