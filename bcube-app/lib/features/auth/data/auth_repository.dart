import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/user.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_envelope.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/api_providers.dart';
import '../../../core/session/session.dart';
import '../../../core/users/user_repository.dart';

/// `/api/auth` (user-service). Register, password reset and Google sign-in follow in phase 2.
class AuthRepository {
  AuthRepository(this._api, this._users);

  final ApiClient _api;
  final UserRepository _users;

  Future<Session> login({required String email, required String password}) async {
    final envelope = await _api.post(
      '/api/auth/login',
      authenticated: false,
      body: {'email': email.trim(), 'password': password},
      decode: (data) => asJsonMap(data),
    );
    final jwt = envelope.data;
    final token = jwt['token'];
    if (token is! String || token.isEmpty) {
      throw const ApiException(ApiErrorKind.decoding);
    }

    // The login answer already carries the user; the full profile is loaded on top when possible.
    final fromLogin = User.fromJson(jwt);
    try {
      return Session(
        token: token,
        user: await _users.getUser(fromLogin.id, token: token),
      );
    } on ApiException {
      return Session(token: token, user: fromLogin);
    }
  }
}

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(ref.watch(apiClientProvider), ref.watch(userRepositoryProvider)),
);
