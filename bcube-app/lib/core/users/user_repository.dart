import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/user.dart';
import '../network/api_client.dart';
import '../network/api_envelope.dart';
import '../network/api_providers.dart';

/// `/api/users` (user-service): the signed-in user's own account.
class UserRepository {
  UserRepository(this._api);

  final ApiClient _api;

  Future<User> getUser(int id, {String? token}) async {
    final envelope = await _api.get('/api/users/$id', token: token, decode: (data) => User.fromJson(asJsonMap(data)));
    return envelope.data;
  }

  /// `PUT /api/users/me`. The backend requires all of first name, last name and phone; it
  /// ignores name and [email] changes of Google accounts.
  Future<User> updateOwnProfile({
    required User user,
    required String firstName,
    required String lastName,
    required String phone,
    String? email,
  }) async {
    final envelope = await _api.put(
      '/api/users/me',
      body: {
        'id': user.id,
        'email': (email ?? user.email).trim(),
        'firstName': firstName.trim(),
        'lastName': lastName.trim(),
        'phone': phone.trim(),
      },
      decode: (data) => User.fromJson(asJsonMap(data)),
    );
    return envelope.data;
  }

  /// `DELETE /api/users/me`. Refused (with the backend's reason) while bookings are open.
  Future<void> deleteOwnAccount() async {
    await _api.delete('/api/users/me', decode: ignoreData);
  }
}

final userRepositoryProvider = Provider<UserRepository>((ref) => UserRepository(ref.watch(apiClientProvider)));
