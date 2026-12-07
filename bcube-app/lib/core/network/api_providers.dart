import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/api_base_url.dart';
import '../session/session_controller.dart';
import 'api_client.dart';
import 'auth_interceptor.dart';

final dioProvider = Provider<Dio>((ref) {
  final dio = Dio(
    BaseOptions(
      baseUrl: ref.watch(apiBaseUrlProvider),
      connectTimeout: const Duration(seconds: 8),
      receiveTimeout: const Duration(seconds: 20),
      contentType: Headers.jsonContentType,
      headers: {'Accept': 'application/json'},
    ),
  );
  dio.interceptors.add(
    AuthInterceptor(
      // Read lazily: the session itself uses this client while it restores.
      readToken: () => ref.read(sessionControllerProvider).value?.token,
      onSessionRejected: () => ref.read(sessionControllerProvider.notifier).logout(),
      refreshToken: () => ref.read(sessionControllerProvider.notifier).refreshToken(),
      retry: dio.fetch,
    ),
  );
  ref.onDispose(dio.close);
  return dio;
});

final apiClientProvider = Provider<ApiClient>((ref) => ApiClient(ref.watch(dioProvider)));
