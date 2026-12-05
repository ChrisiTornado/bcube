import 'package:app/core/network/api_client.dart';
import 'package:app/core/network/api_envelope.dart';
import 'package:app/core/network/api_exception.dart';
import 'package:app/core/network/auth_interceptor.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

/// Answers every request with a fixed status and body, and records what was sent.
class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.status, this.body);

  final int status;
  final String body;
  RequestOptions? lastRequest;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    lastRequest = options;
    return ResponseBody.fromString(
      body,
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  group('ApiException.backendMessage', () {
    test('prefers message, then data.message, then data string', () {
      expect(ApiException.backendMessage({'message': 'Falsches Passwort'}), 'Falsches Passwort');
      expect(
        ApiException.backendMessage({
          'message': ' ',
          'data': {'message': 'Studio belegt'},
        }),
        'Studio belegt',
      );
      expect(ApiException.backendMessage({'data': 'E-Mail existiert'}), 'E-Mail existiert');
      expect(ApiException.backendMessage('not json'), isNull);
      expect(ApiException.backendMessage({'message': null}), isNull);
    });

    test('maps status codes', () {
      expect(ApiException.kindForStatus(401), ApiErrorKind.unauthorized);
      expect(ApiException.kindForStatus(409), ApiErrorKind.conflict);
      expect(ApiException.kindForStatus(503), ApiErrorKind.server);
      expect(ApiException.kindForStatus(418), ApiErrorKind.unknown);
    });
  });

  group('PageResponse', () {
    test('decodes content and uses last, else totalPages', () {
      final page = PageResponse.fromJson({
        'content': [
          {'id': 1},
          {'id': 2},
        ],
        'totalPages': 3,
        'number': 0,
      }, (json) => json['id'] as int);
      expect(page.content, [1, 2]);
      expect(page.isLastPage(0), isFalse);
      expect(page.isLastPage(2), isTrue);

      final withLast = PageResponse.fromJson({'content': [], 'totalPages': 0, 'last': true}, (j) => j);
      expect(withLast.isLastPage(0), isTrue);
    });
  });

  group('ApiClient', () {
    ApiClient clientFor(_FakeAdapter adapter, {String? sessionToken, void Function()? onRejected}) {
      final dio = Dio(BaseOptions(baseUrl: 'http://test'))..httpClientAdapter = adapter;
      dio.interceptors.add(AuthInterceptor(readToken: () => sessionToken, onSessionRejected: onRejected ?? () {}));
      return ApiClient(dio);
    }

    test('unwraps the envelope', () async {
      final adapter = _FakeAdapter(200, '{"message":"ok","data":{"id":7}}');
      final envelope = await clientFor(adapter).get('/x', decode: (d) => asJsonMap(d)['id']);
      expect(envelope.message, 'ok');
      expect(envelope.data, 7);
    });

    test('sends the session token, but not on public calls', () async {
      final adapter = _FakeAdapter(200, '{"message":"ok","data":null}');
      final client = clientFor(adapter, sessionToken: 'abc');

      await client.get('/private', decode: ignoreData);
      expect(adapter.lastRequest!.headers['Authorization'], 'Bearer abc');

      await client.get('/public', authenticated: false, decode: ignoreData);
      expect(adapter.lastRequest!.headers.containsKey('Authorization'), isFalse);
    });

    test('an explicit token overrides the session token', () async {
      final adapter = _FakeAdapter(200, '{"message":"ok","data":null}');
      await clientFor(adapter, sessionToken: 'abc').get('/x', token: 'other', decode: ignoreData);
      expect(adapter.lastRequest!.headers['Authorization'], 'Bearer other');
    });

    test('turns errors into ApiException with the backend message', () async {
      final adapter = _FakeAdapter(409, '{"message":"Zeitraum bereits gebucht","data":null}');
      await expectLater(
        clientFor(adapter).post('/x', decode: ignoreData),
        throwsA(
          isA<ApiException>()
              .having((e) => e.kind, 'kind', ApiErrorKind.conflict)
              .having((e) => e.serverMessage, 'serverMessage', 'Zeitraum bereits gebucht'),
        ),
      );
    });

    test('reports undecodable data as decoding error', () async {
      final adapter = _FakeAdapter(200, '{"message":"ok","data":"no map"}');
      await expectLater(
        clientFor(adapter).get('/x', decode: asJsonMap),
        throwsA(isA<ApiException>().having((e) => e.kind, 'kind', ApiErrorKind.decoding)),
      );
    });

    test('a 401 for the session token ends the session; other 401s do not', () async {
      var rejected = 0;
      final adapter = _FakeAdapter(401, '{"message":"Ungültige Anmeldedaten"}');

      final client = clientFor(adapter, sessionToken: 'abc', onRejected: () => rejected++);
      await expectLater(client.get('/x', decode: ignoreData), throwsA(isA<ApiException>()));
      expect(rejected, 1);

      // Login (no token) and restore (explicit, different token) must not log out.
      await expectLater(client.post('/login', authenticated: false, decode: ignoreData), throwsA(isA<ApiException>()));
      await expectLater(client.get('/x', token: 'stale', decode: ignoreData), throwsA(isA<ApiException>()));
      expect(rejected, 1);
    });
  });
}
