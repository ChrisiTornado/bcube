import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/user.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_envelope.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/api_providers.dart';
import '../../../core/session/session.dart';
import '../../../core/users/user_repository.dart';

/// A successful sign-in plus the backend's greeting ("Login erfolgreich, willkommen zurück …").
typedef SignInResult = ({Session session, String message});

/// `/api/auth` (user-service): email/password sign-in, registration and password reset.
/// Every call here is public (no session token).
class AuthRepository {
  AuthRepository(this._api, this._users);

  final ApiClient _api;
  final UserRepository _users;

  Future<SignInResult> login({required String email, required String password}) =>
      _signIn('/api/auth/login', {'email': email.trim(), 'password': password});

  /// Creates the account; no session yet. Returns the address the code went to and the message.
  Future<({String email, String message})> register({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
    required String phone,
    required String street,
    required String plz,
    required String city,
    required String country,
    required bool acceptTerms,
    required bool confirmAdult,
  }) async {
    final envelope = await _api.post(
      '/api/auth/register',
      authenticated: false,
      body: {
        'email': email.trim(),
        'password': password,
        'firstName': firstName.trim(),
        'lastName': lastName.trim(),
        'phone': phone.trim(),
        'street': street.trim(),
        'plz': plz.trim(),
        'city': city.trim(),
        'country': country.trim(),
        'acceptTerms': acceptTerms,
        'confirmAdult': confirmAdult,
      },
      decode: asJsonMap,
    );
    final address = envelope.data['email'];
    return (email: address is String ? address : email.trim(), message: envelope.message);
  }

  /// The code from the sign-up mail: confirms the address and signs in (the only way into a new account).
  Future<SignInResult> verifyEmail({required String email, required String code}) =>
      _signIn('/api/auth/verify-email', {'email': email.trim(), 'code': code});

  /// A new sign-up code; the server answers the same for any address. Returns its message.
  Future<String> resendSignUpCode(String email) async {
    final envelope = await _api.post(
      '/api/auth/verify-email/resend',
      authenticated: false,
      body: {'email': email.trim()},
      decode: ignoreData,
    );
    return envelope.message;
  }

  /// Step 1 of the reset: the backend mails a 6-digit code. Returns the backend message.
  Future<String> requestPasswordReset(String email) async {
    final envelope = await _api.post(
      '/api/auth/reset-password',
      authenticated: false,
      body: {'email': email.trim()},
      decode: ignoreData,
    );
    return envelope.message;
  }

  /// Step 2: checks the code and returns the single-use reset token that step 3 needs.
  Future<String> verifyResetCode({required String email, required String code}) async {
    final envelope = await _api.post(
      '/api/auth/verify-code',
      authenticated: false,
      body: {'email': email.trim(), 'code': code},
      decode: (data) => asJsonMap(data)['resetToken'],
    );
    final token = envelope.data;
    if (token is! String || token.isEmpty) throw const ApiException(ApiErrorKind.decoding);
    return token;
  }

  /// Step 3: sets the new password. Returns the backend message.
  Future<String> changePassword({required String email, required String resetToken, required String password}) async {
    final envelope = await _api.post(
      '/api/auth/change-password',
      authenticated: false,
      body: {'email': email.trim(), 'resetToken': resetToken, 'password': password},
      decode: ignoreData,
    );
    return envelope.message;
  }

  /// Login and the sign-up code both answer with a JwtResponse.
  Future<SignInResult> _signIn(String path, Map<String, Object?> body) async {
    final envelope = await _api.post(path, authenticated: false, body: body, decode: asJsonMap);
    final jwt = envelope.data;
    final token = jwt['token'];
    if (token is! String || token.isEmpty) throw const ApiException(ApiErrorKind.decoding);
    final refresh = jwt['refreshToken'];
    return (
      session: await completeSession(token, User.fromJson(jwt), refreshToken: refresh is String ? refresh : null),
      message: envelope.message,
    );
  }

  /// The sign-in answer already carries the user; the full profile is loaded on top when possible.
  Future<Session> completeSession(String token, User fromSignIn, {String? refreshToken}) async {
    try {
      return Session(
        token: token,
        refreshToken: refreshToken,
        user: await _users.getUser(fromSignIn.id, token: token),
      );
    } on ApiException {
      return Session(token: token, refreshToken: refreshToken, user: fromSignIn);
    }
  }
}

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(ref.watch(apiClientProvider), ref.watch(userRepositoryProvider)),
);
