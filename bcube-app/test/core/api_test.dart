import 'package:app/core/network/api_envelope.dart';
import 'package:app/core/network/api_exception.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_http.dart';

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
    test('unwraps the envelope', () async {
      final adapter = FakeHttpAdapter.always(okResponse({'id': 7}));
      final envelope = await fakeApiClient(adapter).get('/x', decode: (d) => asJsonMap(d)['id']);
      expect(envelope.message, 'ok');
      expect(envelope.data, 7);
    });

    test('sends the session token, but not on public calls', () async {
      final adapter = FakeHttpAdapter.always(okResponse(null));
      final client = fakeApiClient(adapter, sessionToken: 'abc');

      await client.get('/private', decode: ignoreData);
      expect(adapter.last.headers['Authorization'], 'Bearer abc');

      await client.get('/public', authenticated: false, decode: ignoreData);
      expect(adapter.last.headers.containsKey('Authorization'), isFalse);
    });

    test('an explicit token overrides the session token', () async {
      final adapter = FakeHttpAdapter.always(okResponse(null));
      await fakeApiClient(adapter, sessionToken: 'abc').get('/x', token: 'other', decode: ignoreData);
      expect(adapter.last.headers['Authorization'], 'Bearer other');
    });

    test('turns errors into ApiException with the backend message', () async {
      final adapter = FakeHttpAdapter.always(errorResponse(409, 'Zeitraum bereits gebucht'));
      await expectLater(
        fakeApiClient(adapter).post('/x', decode: ignoreData),
        throwsA(
          isA<ApiException>()
              .having((e) => e.kind, 'kind', ApiErrorKind.conflict)
              .having((e) => e.serverMessage, 'serverMessage', 'Zeitraum bereits gebucht'),
        ),
      );
    });

    test('reports undecodable data as decoding error', () async {
      final adapter = FakeHttpAdapter.always(okResponse('no map'));
      await expectLater(
        fakeApiClient(adapter).get('/x', decode: asJsonMap),
        throwsA(isA<ApiException>().having((e) => e.kind, 'kind', ApiErrorKind.decoding)),
      );
    });

    test('a 401 for the session token ends the session; other 401s do not', () async {
      var rejected = 0;
      final adapter = FakeHttpAdapter.always(errorResponse(401, 'Ungültige Anmeldedaten'));

      final client = fakeApiClient(adapter, sessionToken: 'abc', onSessionRejected: () => rejected++);
      await expectLater(client.get('/x', decode: ignoreData), throwsA(isA<ApiException>()));
      expect(rejected, 1);

      // Login (no token) and restore (explicit, different token) must not log out.
      await expectLater(client.post('/login', authenticated: false, decode: ignoreData), throwsA(isA<ApiException>()));
      await expectLater(client.get('/x', token: 'stale', decode: ignoreData), throwsA(isA<ApiException>()));
      expect(rejected, 1);
    });
  });
}
