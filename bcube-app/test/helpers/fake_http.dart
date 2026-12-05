import 'dart:convert';

import 'package:app/core/network/api_client.dart';
import 'package:app/core/network/auth_interceptor.dart';
import 'package:dio/dio.dart';

/// A canned HTTP answer.
typedef FakeResponse = ({int status, Object? body});

FakeResponse okResponse(Object? data, {String message = 'ok'}) =>
    (status: 200, body: {'message': message, 'data': data});

FakeResponse errorResponse(int status, String message) => (status: status, body: {'message': message, 'data': null});

/// Answers requests from a table keyed by `"METHOD /path"` and records every request, so
/// repository tests can check what was sent. Unknown routes answer 404.
class FakeHttpAdapter implements HttpClientAdapter {
  FakeHttpAdapter([Map<String, FakeResponse>? routes]) : routes = {...?routes}, fallback = null;

  /// Gives [response] for every request.
  FakeHttpAdapter.always(FakeResponse response) : routes = {}, fallback = response;

  final Map<String, FakeResponse> routes;
  final FakeResponse? fallback;
  final List<RequestOptions> requests = [];

  RequestOptions get last => requests.last;

  /// Decoded JSON body of the last request.
  Object? get lastBody => last.data;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final response =
        routes['${options.method} ${options.path}'] ?? fallback ?? errorResponse(404, 'not found: ${options.path}');
    return ResponseBody.fromString(
      response.body is String ? response.body! as String : jsonEncode(response.body),
      response.status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

/// An ApiClient on top of [adapter], with the real auth interceptor.
ApiClient fakeApiClient(FakeHttpAdapter adapter, {String? sessionToken, void Function()? onSessionRejected}) {
  final dio = Dio(BaseOptions(baseUrl: 'http://test'))..httpClientAdapter = adapter;
  dio.interceptors.add(AuthInterceptor(readToken: () => sessionToken, onSessionRejected: onSessionRejected ?? () {}));
  return ApiClient(dio);
}
