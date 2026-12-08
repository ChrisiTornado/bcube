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
    required String street,
    required String plz,
    required String city,
    required String country,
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
        'street': street.trim(),
        'plz': plz.trim(),
        'city': city.trim(),
        'country': country.trim(),
      },
      decode: (data) => User.fromJson(asJsonMap(data)),
    );
    return envelope.data;
  }

  /// Accepts the current terms and confirms the age.
  Future<User> acceptTerms() async {
    final envelope = await _api.post(
      '/api/users/me/terms',
      body: {'acceptTerms': true, 'confirmAdult': true},
      decode: (data) => User.fromJson(asJsonMap(data)),
    );
    return envelope.data;
  }

  /// Null (or all empty) removes it. Returns the user and the backend message.

  Future<User> updatePreferences({required bool bookingReminders}) async {
    final envelope = await _api.put(
      '/api/users/me/preferences',
      body: {'bookingReminders': bookingReminders},
      decode: (data) => User.fromJson(asJsonMap(data)),
    );
    return envelope.data;
  }

  /// The code sent to the new address from the profile: from now on the account uses it.
  Future<User> confirmEmailChange(String code) async {
    final envelope = await _api.post(
      '/api/users/me/email-change/confirm',
      body: {'code': code},
      decode: (data) => User.fromJson(asJsonMap(data)),
    );
    return envelope.data;
  }

  /// A new code to the new address (at most a few times). Returns the backend message.
  Future<String> resendEmailChangeCode() async {
    final envelope = await _api.post('/api/users/me/email-change/resend', body: const {}, decode: ignoreData);
    return envelope.message;
  }

  /// Keeps the current address.
  Future<User> cancelEmailChange() async {
    final envelope = await _api.delete('/api/users/me/email-change', decode: (data) => User.fromJson(asJsonMap(data)));
    return envelope.data;
  }

  /// The account's language (`de`/`en`): the web and the emails follow it.
  Future<User> updateLanguage(String language) async {
    final envelope = await _api.put(
      '/api/users/me/language',
      body: {'language': language},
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
