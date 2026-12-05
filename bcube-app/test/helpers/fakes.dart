import 'package:app/core/config/api_base_url.dart';
import 'package:app/core/models/user.dart';
import 'package:app/core/network/api_exception.dart';
import 'package:app/core/session/session.dart';
import 'package:app/core/session/session_storage.dart';
import 'package:app/core/users/user_repository.dart';
import 'package:app/features/auth/data/auth_repository.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class InMemorySessionStorage implements SessionStorage {
  InMemorySessionStorage([this.session]);

  Session? session;

  @override
  Future<Session?> read() async => session;

  @override
  Future<void> write(Session value) async => session = value;

  @override
  Future<void> clear() async => session = null;
}

class MockUserRepository extends Mock implements UserRepository {}

class MockAuthRepository extends Mock implements AuthRepository {}

const testUser = User(
  id: 1,
  email: 'max@bcube.at',
  role: UserRole.user,
  firstName: 'Max',
  lastName: 'Muster',
  phone: '+43 660 1234567',
);
const testAdmin = User(
  id: 2,
  email: 'admin@bcube.at',
  role: UserRole.admin,
  firstName: 'Ada',
  lastName: 'Admin',
  phone: '+43 1 234567',
);

/// What a first Google sign-in typically gives: no phone.
const googleUser = User(id: 3, email: 'gina@gmail.com', role: UserRole.user, firstName: 'Gina', lastName: 'Google');

const unauthorized = ApiException(ApiErrorKind.unauthorized, statusCode: 401);
const offline = ApiException(ApiErrorKind.network);

/// Provider overrides for a test app. `installed: false` simulates the first start after install.
Future<List<Override>> testOverrides({
  required InMemorySessionStorage storage,
  UserRepository? users,
  AuthRepository? auth,
  bool installed = true,
}) async {
  SharedPreferences.setMockInitialValues({if (installed) 'bcube.installed': true});
  final prefs = await SharedPreferences.getInstance();
  return [
    sharedPreferencesProvider.overrideWithValue(prefs),
    sessionStorageProvider.overrideWithValue(storage),
    userRepositoryProvider.overrideWithValue(users ?? MockUserRepository()),
    if (auth != null) authRepositoryProvider.overrideWithValue(auth),
  ];
}
