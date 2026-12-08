import 'dart:convert';

import 'package:dio/dio.dart';

/// What went wrong, independent of language. Widgets turn it into text with
/// `ApiException.describe` (see api_error_text.dart), so the network layer has no UI strings.
enum ApiErrorKind {
  network,
  unauthorized,
  forbidden,
  notFound,
  conflict,
  badRequest,
  invalidInput,
  tooManyRequests,
  server,
  decoding,
  unknown,
}

class ApiException implements Exception {
  const ApiException(this.kind, {this.serverMessage, this.statusCode, this.data});

  final ApiErrorKind kind;

  /// The backend's own (German) message from the `{message, data}` envelope, if it sent one.
  /// Shown in preference to the generic text, as the iOS app and the web app do.
  final String? serverMessage;
  final int? statusCode;

  /// The envelope's `data` when it is an object (e.g. `{verificationRequired, email}`).
  final Map<String, Object?>? data;

  /// Login with the right password to an account whose address is not confirmed yet: its address
  /// (the server sent a code); null otherwise.
  String? get verificationRequiredEmail {
    final email = data?['email'];
    return statusCode == 403 && data?['verificationRequired'] == true && email is String ? email : null;
  }

  bool get isUnauthorized => kind == ApiErrorKind.unauthorized;

  factory ApiException.fromDio(DioException error) {
    final response = error.response;
    if (response == null) {
      return switch (error.type) {
        DioExceptionType.connectionTimeout ||
        DioExceptionType.sendTimeout ||
        DioExceptionType.receiveTimeout ||
        DioExceptionType.connectionError => const ApiException(ApiErrorKind.network),
        _ => const ApiException(ApiErrorKind.unknown),
      };
    }
    final status = response.statusCode ?? 0;
    final body = response.data;
    final data = body is Map ? body['data'] : null;
    return ApiException(
      kindForStatus(status),
      serverMessage: backendMessage(body),
      statusCode: status,
      data: data is Map ? data.map((key, value) => MapEntry('$key', value)) : null,
    );
  }

  static ApiErrorKind kindForStatus(int status) => switch (status) {
    400 => ApiErrorKind.badRequest,
    401 => ApiErrorKind.unauthorized,
    403 => ApiErrorKind.forbidden,
    404 => ApiErrorKind.notFound,
    409 => ApiErrorKind.conflict,
    422 => ApiErrorKind.invalidInput,
    429 => ApiErrorKind.tooManyRequests,
    >= 500 && < 600 => ApiErrorKind.server,
    _ => ApiErrorKind.unknown,
  };

  /// Reads `message`, then `data.message`, then `data` when it is a plain string - the shapes
  /// the services' error handlers produce.
  static String? backendMessage(Object? body) {
    // Error bodies of byte requests (ApiClient.getBytes) arrive undecoded.
    if (body is List<int>) body = _tryDecodeJson(body);
    if (body is! Map) return null;
    final data = body['data'];
    final candidates = <Object?>[body['message'], data is Map ? data['message'] : data];
    for (final candidate in candidates) {
      if (candidate is String && candidate.trim().isNotEmpty) return candidate.trim();
    }
    return null;
  }

  @override
  String toString() => 'ApiException($kind, status: $statusCode, message: $serverMessage)';
}

Object? _tryDecodeJson(List<int> bytes) {
  try {
    return jsonDecode(utf8.decode(bytes));
  } on FormatException {
    return null;
  }
}
