import 'package:dio/dio.dart';

import 'api_client.dart';

/// Adds the session's bearer token. When the backend rejects it (it runs out after 15 minutes),
/// renews it once with the refresh token and repeats the request; the session ends only when the
/// renewal is refused.
class AuthInterceptor extends Interceptor {
  AuthInterceptor({required this.readToken, required this.onSessionRejected, this.refreshToken, this.retry});

  final String? Function() readToken;
  final void Function() onSessionRejected;

  /// A new token, null when the session was ended; throws when the server is unreachable.
  final Future<String?> Function()? refreshToken;

  /// Sends a request again (the same Dio, with this interceptor).
  final Future<Response<Object?>> Function(RequestOptions options)? retry;

  static const _retriedKey = 'bcube.retried';

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final authenticated = options.extra[ApiClient.authenticatedKey] != false;
    if (authenticated && !options.headers.containsKey('Authorization')) {
      final token = readToken();
      if (token != null) options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
    // Only a 401 for a session token counts. A wrong password at login (also 401) or a stale
    // token during restore must not.
    final options = err.requestOptions;
    final sentHeader = options.headers['Authorization'];
    final token = readToken();
    if (err.response?.statusCode != 401 ||
        token == null ||
        sentHeader is! String ||
        options.extra[_retriedKey] == true) {
      return handler.next(err);
    }

    String? fresh = token;
    if (sentHeader == 'Bearer $token') {
      if (refreshToken == null || retry == null) {
        onSessionRejected();
        return handler.next(err);
      }
      try {
        fresh = await refreshToken!();
      } on Object {
        return handler.next(err); // Unreachable: keep the session, report the error.
      }
      if (fresh == null) {
        onSessionRejected();
        return handler.next(err);
      }
    }
    // Sent with an older token (renewed meanwhile) or just renewed: once more with the current one.
    if (retry == null) return handler.next(err);
    options.headers['Authorization'] = 'Bearer $fresh';
    options.extra[_retriedKey] = true;
    try {
      handler.resolve(await retry!(options));
    } on DioException catch (again) {
      handler.next(again);
    }
  }
}
