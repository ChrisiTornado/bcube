import 'package:dio/dio.dart';

import 'api_client.dart';

/// Adds the session's bearer token and ends the session when the backend rejects it.
class AuthInterceptor extends Interceptor {
  AuthInterceptor({required this.readToken, required this.onSessionRejected});

  final String? Function() readToken;
  final void Function() onSessionRejected;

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
  void onError(DioException err, ErrorInterceptorHandler handler) {
    // Only a 401 for the *current* session token logs out. A wrong password at login (also 401)
    // or a stale token during restore must not.
    final sentHeader = err.requestOptions.headers['Authorization'];
    final token = readToken();
    if (err.response?.statusCode == 401 && token != null && sentHeader == 'Bearer $token') {
      onSessionRejected();
    }
    handler.next(err);
  }
}
