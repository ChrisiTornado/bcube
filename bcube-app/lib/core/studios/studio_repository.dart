import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/api_base_url.dart';
import '../models/studio.dart';
import '../network/api_client.dart';
import '../network/api_envelope.dart';
import '../network/api_providers.dart';

/// `/api/studios` (studio-service). Reading studios is public; the session token is sent anyway.
class StudioRepository {
  StudioRepository(this._api);

  final ApiClient _api;

  Future<PageResponse<Studio>> getStudiosPage({required int page, int size = 10}) async {
    final envelope = await _api.get(
      '/api/studios/page',
      query: {'page': page, 'size': size},
      decode: (data) => PageResponse.fromJson(data, Studio.fromJson),
    );
    return envelope.data;
  }

  /// Every studio, fetched page by page (the map shows them all at once).
  Future<List<Studio>> getAllStudios() async {
    final all = <Studio>[];
    for (var page = 0; ; page++) {
      final response = await getStudiosPage(page: page, size: 50);
      all.addAll(response.content);
      if (page >= response.totalPages - 1) return all;
    }
  }

  Future<Studio> getStudio(int id) async {
    final envelope = await _api.get('/api/studios/$id', decode: (data) => Studio.fromJson(asJsonMap(data)));
    return envelope.data;
  }
}

final studioRepositoryProvider = Provider<StudioRepository>((ref) => StudioRepository(ref.watch(apiClientProvider)));

/// Turns the relative image paths of a [Studio] into absolute URLs on the current server.
final apiUrlResolverProvider = Provider<String Function(String path)>((ref) {
  final base = ref.watch(apiBaseUrlProvider);
  return (path) => path.startsWith('http') ? path : '$base${path.startsWith('/') ? '' : '/'}$path';
});
