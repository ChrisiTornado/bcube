// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'studio.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_Studio _$StudioFromJson(Map<String, dynamic> json) => _Studio(
  id: (json['id'] as num).toInt(),
  name: json['name'] as String,
  description: json['description'] as String? ?? '',
  street: json['street'] as String? ?? '',
  plz: (json['plz'] as num?)?.toInt() ?? 0,
  city: json['city'] as String? ?? '',
  country: json['country'] as String? ?? '',
  smartlockId: (json['smartlockId'] as num?)?.toInt(),
  latitude: (json['latitude'] as num?)?.toDouble(),
  longitude: (json['longitude'] as num?)?.toDouble(),
  isActive: json['isActive'] as bool? ?? true,
  hourlyRateCents: (json['hourlyRateCents'] as num?)?.toInt(),
  thumbnailUrl: json['thumbnailUrl'] as String?,
  imageUrls:
      (json['imageUrls'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      const [],
  capacity: (json['capacity'] as num?)?.toInt(),
  sizeSqm: (json['sizeSqm'] as num?)?.toInt(),
  houseRules: json['houseRules'] as String?,
  equipment: (json['equipment'] as List<dynamic>?)
      ?.map((e) => EquipmentItem.fromJson(e as Map<String, dynamic>))
      .toList(),
  accessInstructions: json['accessInstructions'] as String?,
);

Map<String, dynamic> _$StudioToJson(_Studio instance) => <String, dynamic>{
  'id': instance.id,
  'name': instance.name,
  'description': instance.description,
  'street': instance.street,
  'plz': instance.plz,
  'city': instance.city,
  'country': instance.country,
  'smartlockId': instance.smartlockId,
  'latitude': instance.latitude,
  'longitude': instance.longitude,
  'isActive': instance.isActive,
  'hourlyRateCents': instance.hourlyRateCents,
  'thumbnailUrl': instance.thumbnailUrl,
  'imageUrls': instance.imageUrls,
  'capacity': instance.capacity,
  'sizeSqm': instance.sizeSqm,
  'houseRules': instance.houseRules,
  'equipment': instance.equipment,
  'accessInstructions': instance.accessInstructions,
};

_EquipmentItem _$EquipmentItemFromJson(Map<String, dynamic> json) =>
    _EquipmentItem(
      category: json['category'] as String,
      name: json['name'] as String,
    );

Map<String, dynamic> _$EquipmentItemToJson(_EquipmentItem instance) =>
    <String, dynamic>{'category': instance.category, 'name': instance.name};
