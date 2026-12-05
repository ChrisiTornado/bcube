/// Every service answers `{ "message": "...", "data": ... }` (bcube ApiResponse).
class ApiEnvelope<T> {
  const ApiEnvelope({required this.message, required this.data});

  final String message;
  final T data;

  static ApiEnvelope<T> fromJson<T>(Object? json, T Function(Object? data) decodeData) {
    if (json is! Map) {
      throw const FormatException('Expected a JSON object envelope');
    }
    return ApiEnvelope(message: (json['message'] as String?) ?? '', data: decodeData(json['data']));
  }
}

/// Spring `Page<T>` as serialized by the services. `last` and `number` are optional because not
/// every endpoint sends them (same as the iOS `PageResponse`).
class PageResponse<T> {
  const PageResponse({required this.content, required this.totalPages, this.totalElements, this.number, this.last});

  final List<T> content;
  final int totalPages;
  final int? totalElements;
  final int? number;
  final bool? last;

  /// Whether [page] (0-based) is the last one. Falls back to `totalPages` when `last` is missing.
  bool isLastPage(int page) => last ?? page >= (totalPages - 1 < 0 ? 0 : totalPages - 1);

  static PageResponse<T> fromJson<T>(Object? json, T Function(Map<String, dynamic>) decodeItem) {
    if (json is! Map) throw const FormatException('Expected a JSON object page');
    final rawContent = json['content'];
    return PageResponse(
      content: asJsonList(rawContent, decodeItem),
      totalPages: (json['totalPages'] as num?)?.toInt() ?? 0,
      totalElements: (json['totalElements'] as num?)?.toInt(),
      number: (json['number'] as num?)?.toInt(),
      last: json['last'] as bool?,
    );
  }
}

/// Loads every page of a paged endpoint, [pageSize] items at a time, and concatenates them.
/// Use it instead of a hand-written loop (the iOS app had two copies of that loop).
///
/// [maxPages] guards against a backend that never reports the last page.
Future<List<T>> fetchAllPages<T>(
  Future<PageResponse<T>> Function(int page, int size) loadPage, {
  int pageSize = 50,
  int maxPages = 100,
}) async {
  final items = <T>[];
  for (var page = 0; page < maxPages; page++) {
    final response = await loadPage(page, pageSize);
    items.addAll(response.content);
    if (response.content.isEmpty || response.isLastPage(page)) break;
  }
  return items;
}

/// Decoder for endpoints whose `data` is irrelevant (message-only answers).
void ignoreData(Object? _) {}

Map<String, dynamic> asJsonMap(Object? json) {
  if (json is! Map) throw const FormatException('Expected a JSON object');
  return Map<String, dynamic>.from(json);
}

/// Decodes a JSON array of objects, e.g. `data` of `GET /api/studios`.
List<T> asJsonList<T>(Object? json, T Function(Map<String, dynamic>) decodeItem) {
  if (json is! List) throw const FormatException('Expected a JSON array');
  return json.map((item) => decodeItem(asJsonMap(item))).toList();
}
