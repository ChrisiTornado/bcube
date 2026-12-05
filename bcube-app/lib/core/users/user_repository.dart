import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/user.dart';
import '../network/api_client.dart';
import '../network/api_envelope.dart';
import '../network/api_providers.dart';

/// `/api/users` (user-service). Profile editing and account deletion are added with the profile
/// feature; the session only needs [getUser].
class UserRepository {
  UserRepository(this._api);

  final ApiClient _api;

  Future<User> getUser(int id, {String? token}) async {
    final envelope = await _api.get('/api/users/$id', token: token, decode: (data) => User.fromJson(asJsonMap(data)));
    return envelope.data;
  }
}

final userRepositoryProvider = Provider<UserRepository>((ref) => UserRepository(ref.watch(apiClientProvider)));
