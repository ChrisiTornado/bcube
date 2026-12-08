import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/studio.dart';
import '../network/api_client.dart';
import '../network/api_envelope.dart';
import '../network/api_providers.dart';

/// The editable fields of a studio (`CreateStudioRequest` / `UpdateStudioRequest`).
///
/// [latitude]/[longitude]: a pin placed by hand. Without them studio-service geocodes the address
/// (on update only when the address changed). [isActive]: update only; null keeps it, new
/// studios are active.
class StudioDraft {
  const StudioDraft({
    required this.smartlockId,
    required this.name,
    required this.description,
    required this.street,
    required this.plz,
    required this.city,
    required this.country,
    required this.hourlyRateCents,
    this.latitude,
    this.longitude,
    this.isActive,
    this.capacity,
    this.sizeSqm,
    this.houseRules = '',
    this.accessInstructions = '',
    this.equipment = const [],
  });

  final int smartlockId;
  final String name;
  final String description;
  final String street;
  final int plz;
  final String city;
  final String country;
  final int hourlyRateCents;
  final double? latitude;
  final double? longitude;
  final bool? isActive;

  /// Null: not given (sent as 0, which clears it).
  final int? capacity;
  final int? sizeSqm;
  final String houseRules;

  /// Shown to customers on a confirmed booking.
  final String accessInstructions;
  final List<EquipmentItem> equipment;

  Map<String, Object> toJson() => {
    'smartlockId': smartlockId,
    'name': name.trim(),
    'description': description.trim(),
    'street': street.trim(),
    'plz': plz,
    'city': city.trim(),
    'country': country.trim(),
    'hourlyRateCents': hourlyRateCents,
    'latitude': ?latitude,
    'longitude': ?longitude,
    'isActive': ?isActive,
    // Always sent: 0, '' and [] clear them (null would keep the stored value).
    'capacity': capacity ?? 0,
    'sizeSqm': sizeSqm ?? 0,
    'houseRules': houseRules.trim(),
    'accessInstructions': accessInstructions.trim(),
    'equipment': [for (final item in equipment) item.toJson()],
  };
}

/// `/api/admin/studios` (studio-service, ROLE_ADMIN).
class AdminStudioRepository {
  AdminStudioRepository(this._api);

  final ApiClient _api;

  /// Every studio, inactive ones included (the public list shows active ones only).
  Future<PageResponse<Studio>> getStudiosPage({required int page, int size = 10}) async {
    final envelope = await _api.get(
      '/api/admin/studios/page',
      query: {'page': page, 'size': size},
      decode: (data) => PageResponse.fromJson(data, Studio.fromJson),
    );
    return envelope.data;
  }

  /// [images]: as many as `GET /api/studios/rules` asks for; the first is the thumbnail.
  Future<Studio> createStudio(StudioDraft draft, List<Uint8List> images) async {
    final envelope = await _api.post(
      '/api/admin/studios',
      body: {
        ...draft.toJson(),
        'images': [for (final image in images) base64Encode(image)],
      },
      decode: (data) => Studio.fromJson(asJsonMap(data)),
    );
    return envelope.data;
  }

  /// [images] null keeps the gallery. Otherwise the whole gallery in order: the backend keeps
  /// images it already has (matched by content) and processes only new ones.
  Future<Studio> updateStudio(int id, StudioDraft draft, {List<Uint8List>? images}) async {
    final envelope = await _api.put(
      '/api/admin/studios/$id',
      body: {
        ...draft.toJson(),
        if (images != null) 'images': [for (final image in images) base64Encode(image)],
      },
      decode: (data) => Studio.fromJson(asJsonMap(data)),
    );
    return envelope.data;
  }

  /// Also cancels the studio's bookings (refunds, revoked codes) in booking-service.
  Future<void> deleteStudio(int id) => _api.delete('/api/admin/studios/$id', decode: (_) {});

  /// An image the studio already has (its relative URL from [Studio.imageUrls]), to send it back
  /// unchanged when the gallery is reordered or partly replaced.
  Future<Uint8List> downloadImage(String url) => _api.getBytes(url);
}

final adminStudioRepositoryProvider = Provider<AdminStudioRepository>(
  (ref) => AdminStudioRepository(ref.watch(apiClientProvider)),
);
