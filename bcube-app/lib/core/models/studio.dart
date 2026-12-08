import 'package:freezed_annotation/freezed_annotation.dart';

part 'studio.freezed.dart';
part 'studio.g.dart';

/// A bookable cube (`StudioResponse`, studio-service).
///
/// The response also carries every image as base64 (`imageBase64`, `imageGalleryBase64`); the
/// app ignores those and loads [thumbnailUrl]/[imageUrls] instead, which are cacheable.
@freezed
abstract class Studio with _$Studio {
  const Studio._();

  const factory Studio({
    required int id,
    required String name,
    @Default('') String description,
    @Default('') String street,
    @Default(0) int plz,
    @Default('') String city,
    @Default('') String country,
    int? smartlockId,
    double? latitude,
    double? longitude,
    @Default(true) bool isActive,
    int? hourlyRateCents,

    /// Relative to the API base URL, e.g. `/api/studios/1/images/0?size=thumb&v=...`.
    String? thumbnailUrl,
    @Default([]) List<String> imageUrls,

    /// People; null = not given.
    int? capacity,
    int? sizeSqm,
    String? houseRules,

    /// Only in the details (a list has none); null there too when none is listed.
    List<EquipmentItem>? equipment,

    /// Only for admins (customers get it on a confirmed booking).
    String? accessInstructions,
  }) = _Studio;

  factory Studio.fromJson(Map<String, dynamic> json) => _$StudioFromJson(json);

  /// `Alfred-Adler-Straße 55, 1100 Wien`
  String get address => [
    street,
    [if (plz > 0) '$plz', city].where((part) => part.isNotEmpty).join(' '),
  ].where((part) => part.isNotEmpty).join(', ');

  bool get hasCoordinates => latitude != null && longitude != null;
}

/// One piece of equipment; [category] is a key of `StudioPolicy.equipmentCategories`.
@freezed
abstract class EquipmentItem with _$EquipmentItem {
  const factory EquipmentItem({required String category, required String name}) = _EquipmentItem;

  factory EquipmentItem.fromJson(Map<String, dynamic> json) => _$EquipmentItemFromJson(json);
}
