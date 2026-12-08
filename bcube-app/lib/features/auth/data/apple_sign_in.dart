import 'dart:convert';
import 'dart:io' show Platform;
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import '../../../core/models/user.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_envelope.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/api_providers.dart';
import '../../../core/session/session.dart';
import 'auth_repository.dart';

/// Sign in with Apple, iOS only (Apple's own sheet; Android shows no Apple button). The app gives
/// Apple the SHA-256 of a random nonce and sends the raw nonce with the identity token, so
/// user-service (`POST /api/auth/apple`) can check the token was made for this request.
class AppleSignIn {
  AppleSignIn({required this.api, required this.auth});

  final ApiClient api;
  final AuthRepository auth;

  static bool get available => !kIsWeb && Platform.isIOS;

  /// The session, or null when the user cancelled Apple's sheet.
  Future<Session?> signIn() async {
    final nonce = _randomNonce();
    final AuthorizationCredentialAppleID credential;
    try {
      credential = await SignInWithApple.getAppleIDCredential(
        scopes: const [AppleIDAuthorizationScopes.email, AppleIDAuthorizationScopes.fullName],
        nonce: sha256.convert(utf8.encode(nonce)).toString(),
      );
    } on SignInWithAppleAuthorizationException catch (error) {
      if (error.code == AuthorizationErrorCode.canceled) return null;
      rethrow;
    }
    final token = credential.identityToken;
    if (token == null) throw const ApiException(ApiErrorKind.decoding);

    // Apple sends the name only the first time; user-service keeps it.
    final envelope = await api.post(
      '/api/auth/apple',
      authenticated: false,
      body: {
        'identityToken': token,
        'nonce': nonce,
        'firstName': credential.givenName,
        'lastName': credential.familyName,
        // Exchanged for a token that is revoked when the account is deleted (App Store rule).
        'authorizationCode': credential.authorizationCode,
      },
      decode: asJsonMap,
    );
    final jwt = envelope.data;
    final access = jwt['token'];
    if (access is! String || access.isEmpty) throw const ApiException(ApiErrorKind.decoding);
    final refresh = jwt['refreshToken'];
    return auth.completeSession(access, User.fromJson(jwt), refreshToken: refresh is String ? refresh : null);
  }

  static String _randomNonce([int length = 32]) {
    final random = Random.secure();
    return List.generate(length, (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
  }
}

final appleSignInProvider = Provider<AppleSignIn>(
  (ref) => AppleSignIn(api: ref.watch(apiClientProvider), auth: ref.watch(authRepositoryProvider)),
);
