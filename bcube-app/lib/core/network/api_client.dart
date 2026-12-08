import 'dart:typed_data';

import '../../app/language.dart';

import 'package:dio/dio.dart';

import 'api_envelope.dart';
import 'api_exception.dart';

/// Thin wrapper over Dio: unwraps the `{message, data}` envelope and turns every failure into an
/// [ApiException]. Repositories only pass a path and a decoder for `data`.
class ApiClient {
  ApiClient(this._dio);

  final Dio _dio;

  /// Request option key: `false` sends the request without the session token (public endpoints).
  static const authenticatedKey = 'bcube.authenticated';

  Future<ApiEnvelope<T>> get<T>(
    String path, {
    required T Function(Object? data) decode,
    Map<String, Object?>? query,
    bool authenticated = true,
    String? token,
  }) => _send('GET', path, decode: decode, query: query, authenticated: authenticated, token: token);

  Future<ApiEnvelope<T>> post<T>(
    String path, {
    required T Function(Object? data) decode,
    Object? body,
    bool authenticated = true,
    String? token,
  }) => _send('POST', path, decode: decode, body: body, authenticated: authenticated, token: token);

  Future<ApiEnvelope<T>> put<T>(String path, {required T Function(Object? data) decode, Object? body, String? token}) =>
      _send('PUT', path, decode: decode, body: body, token: token);

  Future<ApiEnvelope<T>> patch<T>(
    String path, {
    required T Function(Object? data) decode,
    Object? body,
    String? token,
  }) => _send('PATCH', path, decode: decode, body: body, token: token);

  Future<ApiEnvelope<T>> delete<T>(String path, {required T Function(Object? data) decode, String? token}) =>
      _send('DELETE', path, decode: decode, token: token);

  /// Raw body of a non-JSON endpoint (e.g. an invoice PDF).
  Future<Uint8List> getBytes(String path) async {
    try {
      final response = await _dio.get<List<int>>(path, options: Options(responseType: ResponseType.bytes));
      return Uint8List.fromList(response.data ?? const []);
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<ApiEnvelope<T>> _send<T>(
    String method,
    String path, {
    required T Function(Object? data) decode,
    Map<String, Object?>? query,
    Object? body,
    bool authenticated = true,
    String? token,
  }) async {
    final Response<Object?> response;
    try {
      response = await _dio.request<Object?>(
        path,
        data: body,
        queryParameters: query == null
            ? null
            : {
                for (final entry in query.entries)
                  if (entry.value != null) entry.key: entry.value,
              },
        options: Options(
          method: method,
          // An explicit token wins over the session's (used while restoring the session).
          // The backend answers (messages, emails) in the app's language; X-Client tells it the source.
          headers: {
            'Accept-Language': AppIntl.languageCode,
            'X-Client': 'app',
            if (token != null) 'Authorization': 'Bearer $token',
          },
          extra: {authenticatedKey: authenticated},
        ),
      );
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }

    try {
      return ApiEnvelope.fromJson(response.data, decode);
    } catch (_) {
      throw ApiException(ApiErrorKind.decoding, statusCode: response.statusCode);
    }
  }
}
