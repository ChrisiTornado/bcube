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

  /// `PUT /api/users/me`. The backend requires all of first name, last name and phone.
  Future<User> updateOwnProfile({
    required User user,
    required String firstName,
    required String lastName,
    required String phone,
  }) async {
    final envelope = await _api.put(
      '/api/users/me',
      body: {
        'id': user.id,
        'email': user.email,
        'firstName': firstName.trim(),
        'lastName': lastName.trim(),
        'phone': phone.trim(),
      },
      decode: (data) => User.fromJson(asJsonMap(data)),
    );
    return envelope.data;
  }
}

final userRepositoryProvider = Provider<UserRepository>((ref) => UserRepository(ref.watch(apiClientProvider)));
