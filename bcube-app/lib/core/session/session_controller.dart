import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/api_base_url.dart';
import '../models/user.dart';
import '../network/api_envelope.dart';
import '../network/api_exception.dart';
import '../network/api_providers.dart';
import '../users/user_repository.dart';
import 'session.dart';
import 'session_storage.dart';

/// The signed-in session, or `null` when signed out. `loading` only while restoring at start.
class SessionController extends AsyncNotifier<Session?> {
  /// The Keychain survives an uninstall on iOS. A fresh install must not log in a previous user.
  static const _installedKey = 'bcube.installed';

  SessionStorage get _storage => ref.read(sessionStorageProvider);

  Future<String?>? _refreshing;

  @override
  Future<Session?> build() async {
    final prefs = ref.read(sharedPreferencesProvider);
    if (prefs.getBool(_installedKey) != true) {
      await _storage.clear();
      await prefs.setBool(_installedKey, true);
      return null;
    }

    var stored = await _storage.read();
    if (stored == null) return null;

    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        final fresh = await ref.read(userRepositoryProvider).getUser(stored!.user.id, token: stored.token);
        final session = stored.copyWith(user: fresh);
        await _storage.write(session);
        return session;
      } on ApiException catch (error) {
        if (!error.isUnauthorized) return stored; // Offline or server down: keep the cached user.
        // The access token ran out while the app was closed: renew it once.
        final renewed = attempt == 0 ? await _renew(stored!) : null;
        if (renewed == null) {
          await _storage.clear();
          return null;
        }
        stored = renewed;
      } on _RenewFailed {
        return stored; // Could not reach the server: try again on the next request.
      }
    }
    return stored;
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

  /// A new access token for the current session, or null when the backend ended the session.
  /// Parallel callers share one renewal. Throws when the server cannot be reached.
  Future<String?> refreshToken() {
    final current = state.value;
    if (current == null) return Future.value(null);
    return _refreshing ??= () async {
      try {
        final renewed = await _renew(current);
        if (renewed == null) return null;
        state = AsyncData(renewed);
        return renewed.token;
      } finally {
        _refreshing = null;
      }
    }();
  }

  /// Exchanges the session's refresh token; null if refused (401), [_RenewFailed] if unreachable.
  Future<Session?> _renew(Session session) async {
    final refresh = session.refreshToken;
    if (refresh == null) return null;
    try {
      final envelope = await ref
          .read(apiClientProvider)
          .post('/api/auth/refresh', authenticated: false, body: {'refreshToken': refresh}, decode: asJsonMap);
      final token = envelope.data['token'];
      final next = envelope.data['refreshToken'];
      if (token is! String || next is! String) return null;
      // The token answer has no settings (billing address, reminders): keep the known ones.
      final fromToken = User.fromJson(envelope.data);
      final user = fromToken.copyWith(
        billingAddress: session.user.billingAddress,
        bookingReminders: session.user.bookingReminders,
        termsAccepted: fromToken.termsAccepted ?? session.user.termsAccepted,
      );
      final renewed = session.copyWith(token: token, refreshToken: next, user: user);
      await _storage.write(renewed);
      return renewed;
    } on ApiException catch (error) {
      if (error.isUnauthorized) return null;
      throw const _RenewFailed();
    }
  }

  /// Ends every session of this account (all devices), then this one locally.
  Future<void> logoutEverywhere() async {
    await ref.read(apiClientProvider).post('/api/auth/logout-all', decode: ignoreData);
    await _storage.clear();
    state = const AsyncData(null);
  }

  Future<void> logout() async {
    final refresh = state.value?.refreshToken;
    await _storage.clear();
    state = const AsyncData(null);
    // Ends the session on the server too; best effort (the local session is gone either way).
    if (refresh != null) {
      try {
        await ref
            .read(apiClientProvider)
            .post('/api/auth/logout', authenticated: false, body: {'refreshToken': refresh}, decode: ignoreData);
      } on ApiException {
        // Offline: the refresh token simply runs out.
      }
    }
  }
}

class _RenewFailed implements Exception {
  const _RenewFailed();
}

final sessionControllerProvider = AsyncNotifierProvider<SessionController, Session?>(SessionController.new);
