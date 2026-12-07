import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/incident.dart';
import '../network/api_client.dart';
import '../network/api_envelope.dart';
import '../network/api_providers.dart';

/// `/api/bookings/incidents` (booking-service, ROLE_ADMIN): problems reported at check-in/out.
class AdminIncidentRepository {
  AdminIncidentRepository(this._api);

  final ApiClient _api;

  /// Newest first; [status] null = all.
  Future<PageResponse<Incident>> getIncidentsPage({required int page, int size = 20, IncidentStatus? status}) async {
    final envelope = await _api.get(
      '/api/bookings/incidents',
      query: {'page': page, 'size': size, 'status': ?status?.json},
      decode: (data) => PageResponse.fromJson(data, Incident.fromJson),
    );
    return envelope.data;
  }

  Future<Incident> getIncident(int id) async {
    final envelope = await _api.get(
      '/api/bookings/incidents/$id',
      decode: (data) => Incident.fromJson(asJsonMap(data)),
    );
    return envelope.data;
  }

  Future<Incident> updateIncident(int id, {required IncidentStatus status, String? adminNote}) async {
    final envelope = await _api.patch(
      '/api/bookings/incidents/$id',
      body: {'status': status.json, 'adminNote': adminNote},
      decode: (data) => Incident.fromJson(asJsonMap(data)),
    );
    return envelope.data;
  }

  /// Open and in-progress incidents (the count next to "Meldungen").
  Future<int> getUnresolvedCount() async {
    final envelope = await _api.get(
      '/api/bookings/incidents/unresolved-count',
      decode: (data) => (data as num).toInt(),
    );
    return envelope.data;
  }
}

final adminIncidentRepositoryProvider = Provider<AdminIncidentRepository>(
  (ref) => AdminIncidentRepository(ref.watch(apiClientProvider)),
);
