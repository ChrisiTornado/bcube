import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_web_auth_2/flutter_web_auth_2.dart';

import '../../../core/config/api_base_url.dart';
import '../../../core/models/user.dart';
import '../../../core/session/session.dart';
import 'auth_repository.dart';

/// URL scheme the backend returns to (`oauth.app-redirect-uri` in user-service). It must also be
/// registered for Android in AndroidManifest.xml (flutter_web_auth_2 CallbackActivity).
const oauthCallbackScheme = 'at.bcube.app';

/// Google sign-in through the backend's browser flow, the same one the web app uses:
/// `/oauth2/authorization/google?client=app` -> Google -> backend -> `at.bcube.app://oauth-callback#token=…`.
/// The system browser sheet (ASWebAuthenticationSession / Custom Tab) shares no cookies with the
/// app and the token comes back in the URL fragment.
class GoogleSignIn {
  GoogleSignIn({required this.baseUrl, required this.browser, required this.auth});

  final String baseUrl;
  final WebAuthenticator browser;
  final AuthRepository auth;

  /// The session, or null when the user closed the browser sheet.
  Future<Session?> signIn() async {
    final Uri callback;
    try {
      callback = await browser.authenticate(
        Uri.parse('$baseUrl/oauth2/authorization/google?client=app'),
        oauthCallbackScheme,
      );
    } on PlatformException catch (error) {
      if (error.code == 'CANCELED') return null;
      throw const GoogleSignInException('oauth');
    }

    return switch (parseOAuthCallback(callback)) {
      OAuthSuccess(:final token, :final user, :final refreshToken) => auth.completeSession(
        token,
        user,
        refreshToken: refreshToken,
      ),
      OAuthVerificationPending(:final email) => throw GoogleVerificationRequired(email),
      OAuthFailure(:final code) => throw GoogleSignInException(code),
    };
  }
}

/// Failure codes from the backend: `oauth` (Google or the flow failed), `oauth_email_unverified`.
class GoogleSignInException implements Exception {
  const GoogleSignInException(this.code);

  final String code;

  bool get emailUnverified => code == 'oauth_email_unverified';

  @override
  String toString() => 'GoogleSignInException($code)';
}

/// A new Google account (or one that never entered its code): no session until the code from the
/// mail is entered on the verify-email screen.
class GoogleVerificationRequired implements Exception {
  const GoogleVerificationRequired(this.email);

  final String email;

  @override
  String toString() => 'GoogleVerificationRequired($email)';
}

sealed class OAuthCallback {
  const OAuthCallback();
}

class OAuthSuccess extends OAuthCallback {
  const OAuthSuccess({required this.token, required this.user, this.refreshToken});

  final String token;
  final String? refreshToken;
  final User user;
}

class OAuthVerificationPending extends OAuthCallback {
  const OAuthVerificationPending(this.email);

  final String email;
}

class OAuthFailure extends OAuthCallback {
  const OAuthFailure(this.code);

  final String code;
}

/// Reads the fragment OAuth2LoginSuccessHandler builds:
/// `#token=…&id=…&email=…&role=USER|ADMIN&firstName=…&lastName=…&phone=…`, `#verificationPending=true&email=…`
/// or `#error=<code>`.
/// Anything incomplete counts as the generic `oauth` failure (same as the web app).
OAuthCallback parseOAuthCallback(Uri callback) {
  final params = Uri.splitQueryString(callback.fragment);
  final error = params['error'];
  if (error != null && error.isNotEmpty) return OAuthFailure(error);

  final pendingEmail = params['email'];
  if (params['verificationPending'] == 'true' && pendingEmail != null && pendingEmail.isNotEmpty) {
    return OAuthVerificationPending(pendingEmail);
  }

  final token = params['token'];
  final id = int.tryParse(params['id'] ?? '');
  final email = params['email'];
  final role = switch (params['role']) {
    'USER' => UserRole.user,
    'ADMIN' => UserRole.admin,
    _ => null,
  };
  if (token == null || token.isEmpty || id == null || email == null || email.isEmpty || role == null) {
    return const OAuthFailure('oauth');
  }

  String? optional(String key) {
    final value = params[key]?.trim();
    return value == null || value.isEmpty ? null : value;
  }

  return OAuthSuccess(
    token: token,
    refreshToken: optional('refreshToken'),
    user: User(
      id: id,
      email: email,
      role: role,
      firstName: optional('firstName'),
      lastName: optional('lastName'),
      phone: optional('phone'),
      // Google confirmed the address.
      emailVerified: true,
      language: optional('language'),
    ),
  );
}

/// Opens [url] in the system auth browser and returns the callback URL. Interface for tests.
abstract interface class WebAuthenticator {
  Future<Uri> authenticate(Uri url, String callbackScheme);
}

class SystemWebAuthenticator implements WebAuthenticator {
  const SystemWebAuthenticator();

  @override
  Future<Uri> authenticate(Uri url, String callbackScheme) async {
    final result = await FlutterWebAuth2.authenticate(
      url: url.toString(),
      callbackUrlScheme: callbackScheme,
      // Do not reuse the Google session of another account in Safari/Chrome.
      options: const FlutterWebAuth2Options(preferEphemeral: true),
    );
    return Uri.parse(result);
  }
}

final webAuthenticatorProvider = Provider<WebAuthenticator>((ref) => const SystemWebAuthenticator());

final googleSignInProvider = Provider<GoogleSignIn>(
  (ref) => GoogleSignIn(
    baseUrl: ref.watch(apiBaseUrlProvider),
    browser: ref.watch(webAuthenticatorProvider),
    auth: ref.watch(authRepositoryProvider),
  ),
);
