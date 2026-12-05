import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/api_base_url.dart';
import '../models/user.dart';
import '../network/api_exception.dart';
import '../users/user_repository.dart';
import 'session.dart';
import 'session_storage.dart';

/// The signed-in session, or `null` when signed out. `loading` only while restoring at start.
class SessionController extends AsyncNotifier<Session?> {
  /// The Keychain survives an uninstall on iOS. A fresh install must not log in a previous user.
  static const _installedKey = 'bcube.installed';

  SessionStorage get _storage => ref.read(sessionStorageProvider);

  @override
  Future<Session?> build() async {
    final prefs = ref.read(sharedPreferencesProvider);
    if (prefs.getBool(_installedKey) != true) {
      await _storage.clear();
      await prefs.setBool(_installedKey, true);
      return null;
    }

    final stored = await _storage.read();
    if (stored == null) return null;

    try {
      final fresh = await ref.read(userRepositoryProvider).getUser(stored.user.id, token: stored.token);
      final session = stored.copyWith(user: fresh);
      await _storage.write(session);
      return session;
    } on ApiException catch (error) {
      if (error.isUnauthorized) {
        await _storage.clear();
        return null;
      }
      // Offline or server down: keep the cached user, as the iOS app did.
      return stored;
    }
  }

  Future<void> start(Session session) async {
    await _storage.write(session);
    state = AsyncData(session);
  }

  Future<void> updateUser(User user) async {
    final current = state.value;
    if (current == null) return;
    await start(current.copyWith(user: user));
  }

  Future<void> logout() async {
    await _storage.clear();
    state = const AsyncData(null);
  }
}

final sessionControllerProvider = AsyncNotifierProvider<SessionController, Session?>(SessionController.new);
