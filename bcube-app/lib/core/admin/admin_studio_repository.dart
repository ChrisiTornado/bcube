import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/studio.dart';
import '../network/api_client.dart';
import '../network/api_envelope.dart';
import '../network/api_providers.dart';

/// Every studio shows exactly this many images (studio-service and the web enforce it).
const studioImageCount = 5;

/// The editable fields of a studio (`CreateStudioRequest` / `UpdateStudioRequest`). The backend
/// geocodes the address into coordinates on every save; there is no field for them, nor for the
/// active flag (new studios are active).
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
  });

  final int smartlockId;
  final String name;
  final String description;
  final String street;
  final int plz;
  final String city;
  final String country;
  final int hourlyRateCents;

  Map<String, Object> toJson() => {
    'smartlockId': smartlockId,
    'name': name.trim(),
    'description': description.trim(),
    'street': street.trim(),
    'plz': plz,
    'city': city.trim(),
    'country': country.trim(),
    'hourlyRateCents': hourlyRateCents,
  };
}

/// `/api/admin/studios` (studio-service, ROLE_ADMIN).
class AdminStudioRepository {
  AdminStudioRepository(this._api);

  final ApiClient _api;

  /// [images]: exactly [studioImageCount], the first is the thumbnail.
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
