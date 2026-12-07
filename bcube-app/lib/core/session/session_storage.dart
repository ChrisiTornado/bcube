import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../models/user.dart';
import 'session.dart';

/// Token and user in the Keychain (iOS) / Keystore-backed storage (Android).
class SessionStorage {
  SessionStorage(this._storage);

  final FlutterSecureStorage _storage;

  static const _tokenKey = 'bcube.auth.token';
  static const _userKey = 'bcube.auth.user';
  static const _refreshKey = 'bcube.auth.refresh';

  Future<Session?> read() async {
    final token = await _storage.read(key: _tokenKey);
    final rawUser = await _storage.read(key: _userKey);
    if (token == null || rawUser == null) return null;
    try {
      final user = User.fromJson(jsonDecode(rawUser) as Map<String, dynamic>);
      return Session(
        token: token,
        user: user,
        refreshToken: await _storage.read(key: _refreshKey),
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> write(Session session) async {
    await _storage.write(key: _tokenKey, value: session.token);
    await _storage.write(key: _userKey, value: jsonEncode(session.user.toJson()));
    if (session.refreshToken case final refresh?) {
      await _storage.write(key: _refreshKey, value: refresh);
    } else {
      await _storage.delete(key: _refreshKey);
    }
  }

  Future<void> clear() async {
    await _storage.delete(key: _tokenKey);
    await _storage.delete(key: _userKey);
    await _storage.delete(key: _refreshKey);
  }
}

final secureStorageProvider = Provider<FlutterSecureStorage>((ref) => const FlutterSecureStorage());

final sessionStorageProvider = Provider<SessionStorage>((ref) => SessionStorage(ref.watch(secureStorageProvider)));
