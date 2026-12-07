import 'dart:convert';

import 'package:app/core/network/api_client.dart';
import 'package:app/core/network/api_envelope.dart';
import 'package:app/core/network/api_exception.dart';
import 'package:app/core/network/auth_interceptor.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

/// Accepts only [validToken]; everything else is 401.
class _TokenCheckingAdapter implements HttpClientAdapter {
  _TokenCheckingAdapter(this.validToken);

  String validToken;
  final List<String?> sentTokens = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final header = options.headers['Authorization'] as String?;
    sentTokens.add(header);
    final ok = header == 'Bearer $validToken';
    return ResponseBody.fromString(
      jsonEncode({'message': ok ? 'ok' : 'nope', 'data': ok ? 'payload' : null}),
      ok ? 200 : 401,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late _TokenCheckingAdapter adapter;
  late String sessionToken;
  late int refreshCalls;
  late int rejected;

  ApiClient client({required Future<String?> Function() refresh}) {
    final dio = Dio(BaseOptions(baseUrl: 'http://test'))..httpClientAdapter = adapter;
    dio.interceptors.add(
      AuthInterceptor(
        readToken: () => sessionToken,
        onSessionRejected: () => rejected++,
        refreshToken: () async {
          refreshCalls++;
          return refresh();
        },
        retry: dio.fetch,
      ),
    );
    return ApiClient(dio);
  }

  setUp(() {
    adapter = _TokenCheckingAdapter('new');
    sessionToken = 'old';
    refreshCalls = 0;
    rejected = 0;
  });

  test('an expired token is renewed once and the request repeated', () async {
    final api = client(
      refresh: () async {
        sessionToken = 'new';
        return 'new';
      },
    );

    final envelope = await api.get('/api/x', decode: (data) => data);

    expect(envelope.data, 'payload');
    expect(refreshCalls, 1);
    expect(rejected, 0);
    expect(adapter.sentTokens, ['Bearer old', 'Bearer new']);
  });

  test('a refused renewal ends the session', () async {
    final api = client(refresh: () async => null);

    await expectLater(api.get('/api/x', decode: ignoreData), throwsA(isA<ApiException>()));
    expect(rejected, 1);
  });

  test('an unreachable server keeps the session', () async {
    final api = client(refresh: () async => throw Exception('offline'));

    await expectLater(api.get('/api/x', decode: ignoreData), throwsA(isA<ApiException>()));
    expect(rejected, 0);
  });

  test('a token renewed meanwhile is used without another renewal', () async {
    // The request went out with 'old'; by the time its 401 comes back the session already has 'new'.
    adapter = _TokenCheckingAdapter('new');
    final dio = Dio(BaseOptions(baseUrl: 'http://test'))..httpClientAdapter = adapter;
    dio.interceptors.add(
      AuthInterceptor(
        readToken: () => sessionToken,
        onSessionRejected: () => rejected++,
        refreshToken: () async => fail('no renewal expected'),
        retry: dio.fetch,
      ),
    );
    sessionToken = 'new';
    final envelope = await ApiClient(dio).get('/api/x', decode: (data) => data, token: 'old');

    expect(envelope.data, 'payload');
    expect(adapter.sentTokens, ['Bearer old', 'Bearer new']);
  });

  test('a 401 for a request without the session token (login) is left alone', () async {
    final api = client(refresh: () async => fail('no renewal expected'));

    await expectLater(
      api.post('/api/auth/login', authenticated: false, decode: ignoreData),
      throwsA(isA<ApiException>()),
    );
    expect(refreshCalls, 0);
    expect(rejected, 0);
  });
}
