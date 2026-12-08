import 'package:app/core/models/user.dart';
import 'package:app/core/network/api_exception.dart';
import 'package:app/core/session/session.dart';
import 'package:app/core/users/user_repository.dart';
import 'package:app/features/auth/data/auth_repository.dart';
import 'package:app/features/auth/data/google_sign_in.dart';
import 'package:app/features/auth/domain/password_reset_controller.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/fake_http.dart';
import '../../helpers/fakes.dart';

const _jwt = {
  'token': 'jwt-1',
  'type': 'Bearer',
  'id': 1,
  'email': 'max@bcube.at',
  'role': 'USER',
  'firstName': 'Max',
  'lastName': 'Muster',
  'phone': '+43 660 1234567',
};

const _userResponse = {
  'id': 1,
  'isAdmin': false,
  'email': 'max@bcube.at',
  'firstName': 'Max',
  'lastName': 'Muster',
  'phone': '+43 660 1234567',
};

class _FakeBrowser implements WebAuthenticator {
  _FakeBrowser(this.answer);

  final Future<Uri> Function() answer;
  Uri? opened;
  String? scheme;

  @override
  Future<Uri> authenticate(Uri url, String callbackScheme) {
    opened = url;
    scheme = callbackScheme;
    return answer();
  }
}

void main() {
  group('AuthRepository', () {
    late FakeHttpAdapter http;
    late AuthRepository auth;

    setUp(() {
      http = FakeHttpAdapter({
        'POST /api/auth/login': okResponse(_jwt, message: 'Login erfolgreich, willkommen zurück Max!'),
        'POST /api/auth/register': okResponse(_jwt, message: 'Registrierung erfolgreich, willkommen Max!'),
        'GET /api/users/1': okResponse(_userResponse),
        'POST /api/auth/reset-password': okResponse({'success': true}, message: 'Code erfolgreich gesendet'),
        'POST /api/auth/verify-code': okResponse({'success': true, 'resetToken': 'reset-1'}),
        'POST /api/auth/change-password': okResponse({'success': true}, message: 'Neues Passwort gespeichert'),
      });
      final api = fakeApiClient(http);
      auth = AuthRepository(api, UserRepository(api));
    });

    test('login sends trimmed email, no token, and loads the full user', () async {
      final result = await auth.login(email: ' max@bcube.at ', password: ' pw ');
      expect(http.requests.first.data, {'email': 'max@bcube.at', 'password': ' pw '});
      expect(http.requests.first.headers.containsKey('Authorization'), isFalse);
      expect(http.last.headers['Authorization'], 'Bearer jwt-1');
      expect(result.session.token, 'jwt-1');
      expect(result.session.user.isProfileComplete, isTrue);
      expect(result.message, 'Login erfolgreich, willkommen zurück Max!');
    });

    test('login keeps the user from the JWT answer when loading the profile fails', () async {
      http.routes['GET /api/users/1'] = errorResponse(500, 'kaputt');
      final result = await auth.login(email: 'max@bcube.at', password: 'pw');
      expect(result.session.user.email, 'max@bcube.at');
      expect(result.session.user.role, UserRole.user);
    });

    test('a wrong password surfaces the backend message', () async {
      http.routes['POST /api/auth/login'] = errorResponse(401, 'E-Mail oder Passwort ist falsch');
      await expectLater(
        auth.login(email: 'max@bcube.at', password: 'x'),
        throwsA(isA<ApiException>().having((e) => e.serverMessage, 'message', 'E-Mail oder Passwort ist falsch')),
      );
    });

    test('register sends every field trimmed', () async {
      await auth.register(
        email: 'max@bcube.at ',
        password: 'geheim123',
        firstName: ' Max',
        lastName: 'Muster ',
        phone: ' 0660 1 ',
        street: ' Hauptstraße 1',
        plz: '1100 ',
        city: 'Wien',
        country: 'Österreich',
        acceptTerms: true,
        confirmAdult: true,
      );
      expect(http.requests.first.data, {
        'email': 'max@bcube.at',
        'password': 'geheim123',
        'firstName': 'Max',
        'lastName': 'Muster',
        'phone': '0660 1',
        'street': 'Hauptstraße 1',
        'plz': '1100',
        'city': 'Wien',
        'country': 'Österreich',
        'acceptTerms': true,
        'confirmAdult': true,
      });
    });

    test('password reset: code -> token -> new password with that token', () async {
      expect(await auth.requestPasswordReset('max@bcube.at'), 'Code erfolgreich gesendet');
      expect(await auth.verifyResetCode(email: 'max@bcube.at', code: '123456'), 'reset-1');
      expect(http.lastBody, {'email': 'max@bcube.at', 'code': '123456'});
      expect(
        await auth.changePassword(email: 'max@bcube.at', resetToken: 'reset-1', password: 'neu12345'),
        'Neues Passwort gespeichert',
      );
      expect(http.lastBody, {'email': 'max@bcube.at', 'resetToken': 'reset-1', 'password': 'neu12345'});
    });

    test('verify-code without a token is a decoding error', () async {
      http.routes['POST /api/auth/verify-code'] = okResponse({'success': true});
      await expectLater(
        auth.verifyResetCode(email: 'max@bcube.at', code: '123456'),
        throwsA(isA<ApiException>().having((e) => e.kind, 'kind', ApiErrorKind.decoding)),
      );
    });
  });

  group('PasswordResetController', () {
    test('keeps email and token between the steps and clears them at the end', () async {
      final auth = MockAuthRepository();
      when(() => auth.requestPasswordReset('max@bcube.at')).thenAnswer((_) async => 'gesendet');
      when(() => auth.verifyResetCode(email: 'max@bcube.at', code: '111111')).thenAnswer((_) async => 'tok');
      when(() => auth.changePassword(email: 'max@bcube.at', resetToken: 'tok', password: 'neu12345'))
          .thenAnswer((_) async => 'gespeichert');

      final container = ProviderContainer(overrides: [authRepositoryProvider.overrideWithValue(auth)]);
      addTearDown(container.dispose);
      final reset = container.read(passwordResetProvider.notifier);

      await reset.requestCode(' max@bcube.at ');
      expect(container.read(passwordResetProvider).email, 'max@bcube.at');
      await reset.verifyCode('111111');
      expect(container.read(passwordResetProvider).resetToken, 'tok');
      expect(await reset.changePassword('neu12345'), 'gespeichert');
      expect(container.read(passwordResetProvider).email, isNull);
      expect(container.read(passwordResetProvider).resetToken, isNull);
    });

    test('later steps need the earlier ones', () {
      final container = ProviderContainer(overrides: [authRepositoryProvider.overrideWithValue(MockAuthRepository())]);
      addTearDown(container.dispose);
      expect(() => container.read(passwordResetProvider.notifier).verifyCode('1'), throwsStateError);
    });
  });

  group('parseOAuthCallback', () {
    test('success with all fields', () {
      final result = parseOAuthCallback(
        Uri.parse(
          'at.bcube.app://oauth-callback#token=abc&id=3&email=gina%40gmail.com&role=USER'
          '&firstName=Gina&lastName=&phone=&profileComplete=false&authProvider=GOOGLE',
        ),
      );
      expect(result, isA<OAuthSuccess>());
      final success = result as OAuthSuccess;
      expect(success.token, 'abc');
      expect(success.user.email, 'gina@gmail.com');
      expect(success.user.firstName, 'Gina');
      expect(success.user.lastName, isNull, reason: 'empty values become null');
      expect(success.user.isProfileComplete, isFalse);
    });

    test('admin role', () {
      final result = parseOAuthCallback(
        Uri.parse('at.bcube.app://oauth-callback#token=a&id=1&email=a%40b.at&role=ADMIN'),
      );
      expect((result as OAuthSuccess).user.role, UserRole.admin);
    });

    test('backend errors', () {
      expect(
        parseOAuthCallback(Uri.parse('at.bcube.app://oauth-callback#error=oauth_email_unverified')),
        isA<OAuthFailure>().having((f) => f.code, 'code', 'oauth_email_unverified'),
      );
    });

    test('incomplete or tampered answers are the generic failure', () {
      for (final fragment in [
        '',
        'token=a&id=x&email=a%40b.at&role=USER',
        'token=a&id=1&email=a%40b.at&role=ROOT',
        'id=1&email=a%40b.at&role=USER',
      ]) {
        expect(
          parseOAuthCallback(Uri.parse('at.bcube.app://oauth-callback#$fragment')),
          isA<OAuthFailure>().having((f) => f.code, 'code', 'oauth'),
          reason: fragment,
        );
      }
    });
  });

  group('GoogleSignIn', () {
    late MockAuthRepository auth;

    setUp(() {
      auth = MockAuthRepository();
      registerFallbackValue(googleUser);
      when(() => auth.completeSession(any(), any())).thenAnswer(
        (invocation) async => Session(
          token: invocation.positionalArguments[0] as String,
          user: invocation.positionalArguments[1] as User,
        ),
      );
    });

    test('opens the backend flow for the app and returns the session', () async {
      final browser = _FakeBrowser(
        () async =>
            Uri.parse('at.bcube.app://oauth-callback#token=g1&id=3&email=gina%40gmail.com&role=USER&firstName=Gina'),
      );
      final session = await GoogleSignIn(baseUrl: 'https://bcube.at', browser: browser, auth: auth).signIn();

      expect(browser.opened.toString(), 'https://bcube.at/oauth2/authorization/google?client=app');
      expect(browser.scheme, 'at.bcube.app');
      expect(session?.token, 'g1');
    });

    test('closing the browser sheet is not an error', () async {
      final browser = _FakeBrowser(() async => throw PlatformException(code: 'CANCELED'));
      expect(await GoogleSignIn(baseUrl: 'x', browser: browser, auth: auth).signIn(), isNull);
    });

    test('backend and platform errors become GoogleSignInException', () async {
      final unverified = _FakeBrowser(
        () async => Uri.parse('at.bcube.app://oauth-callback#error=oauth_email_unverified'),
      );
      await expectLater(
        GoogleSignIn(baseUrl: 'x', browser: unverified, auth: auth).signIn(),
        throwsA(isA<GoogleSignInException>().having((e) => e.emailUnverified, 'emailUnverified', isTrue)),
      );

      final broken = _FakeBrowser(() async => throw PlatformException(code: 'EUNKNOWN'));
      await expectLater(
        GoogleSignIn(baseUrl: 'x', browser: broken, auth: auth).signIn(),
        throwsA(isA<GoogleSignInException>().having((e) => e.code, 'code', 'oauth')),
      );
    });
  });
}
