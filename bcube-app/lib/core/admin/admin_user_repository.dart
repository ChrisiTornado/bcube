import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/user.dart';
import '../network/api_client.dart';
import '../network/api_envelope.dart';
import '../network/api_providers.dart';

/// Id and name only (`/api/admin/users/filters`): for pickers.
class UserName {
  const UserName({required this.id, this.firstName, this.lastName});

  factory UserName.fromJson(Map<String, dynamic> json) => UserName(
    id: (json['id'] as num).toInt(),
    firstName: json['firstName'] as String?,
    lastName: json['lastName'] as String?,
  );

  final int id;
  final String? firstName;
  final String? lastName;

  /// "Nachname, Vorname" as on the web's filter.
  String get label {
    final parts = [lastName, firstName].whereType<String>().map((part) => part.trim()).where((part) => part.isNotEmpty);
    return parts.isEmpty ? '#$id' : parts.join(', ');
  }
}

/// `/api/admin/users` (user-service, ROLE_ADMIN).
class AdminUserRepository {
  AdminUserRepository(this._api);

  final ApiClient _api;

  Future<PageResponse<User>> getUsersPage({required int page, int size = 10}) async {
    final envelope = await _api.get(
      '/api/admin/users',
      query: {'page': page, 'size': size},
      decode: (data) => PageResponse.fromJson(data, User.fromJson),
    );
    return envelope.data;
  }

  Future<PageResponse<UserName>> getUserNamesPage({required int page, int size = 50}) async {
    final envelope = await _api.get(
      '/api/admin/users/filters',
      query: {'page': page, 'size': size},
      decode: (data) => PageResponse.fromJson(data, UserName.fromJson),
    );
    return envelope.data;
  }

  /// Any field, including the role. Returns the saved user.
  Future<User> updateUser(
    User user, {
    required String firstName,
    required String lastName,
    required String email,
    required String phone,
    required bool isAdmin,
  }) async {
    final envelope = await _api.put(
      '/api/admin/users/${user.id}',
      body: {
        'id': user.id,
        'firstName': firstName.trim(),
        'lastName': lastName.trim(),
        'email': email.trim(),
        'phone': phone.trim(),
        'isAdmin': isAdmin,
      },
      decode: (data) => User.fromJson(asJsonMap(data)),
    );
    return envelope.data;
  }

  /// Refused (with the backend's reason) while the user has open bookings.
  Future<void> deleteUser(int id) async {
    await _api.delete('/api/admin/users/$id', decode: ignoreData);
  }
}

final adminUserRepositoryProvider = Provider<AdminUserRepository>(
  (ref) => AdminUserRepository(ref.watch(apiClientProvider)),
);
