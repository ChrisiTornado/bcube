import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'env.dart';

/// Overridden in `main()` with the instance loaded before `runApp`.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('sharedPreferencesProvider must be overridden'),
);

/// Debug-only server override (Einstellungen -> Serververbindung), e.g. `http://192.168.0.95:4200`
/// to reach the dev stack from a real phone. Ignored in release builds.
class ServerOverrideController extends Notifier<String?> {
  static const _key = 'bcube.api.baseUrlOverride';

  @override
  String? build() => ref.watch(sharedPreferencesProvider).getString(_key);

  Future<void> set(String? value) async {
    final prefs = ref.read(sharedPreferencesProvider);
    final normalized = normalizeBaseUrl(value);
    if (normalized == null) {
      await prefs.remove(_key);
    } else {
      await prefs.setString(_key, normalized);
    }
    state = normalized;
  }
}

final serverOverrideProvider = NotifierProvider<ServerOverrideController, String?>(ServerOverrideController.new);

final apiBaseUrlProvider = Provider<String>((ref) {
  return resolveApiBaseUrl(
    override: kDebugMode ? ref.watch(serverOverrideProvider) : null,
    configured: Env.apiBaseUrl,
    environment: Env.environment,
    platform: defaultTargetPlatform,
  );
});

/// Order: debug override, then `API_BASE_URL`, then the default for the environment. In dev the
/// default is the web app origin of the local stack (`docker compose up` / `ng serve` on :4200);
/// the Android emulator reaches the host machine through 10.0.2.2, not localhost.
String resolveApiBaseUrl({
  required String? override,
  required String configured,
  required AppEnvironment environment,
  required TargetPlatform platform,
}) {
  final fromOverride = normalizeBaseUrl(override);
  if (fromOverride != null) return fromOverride;

  final fromEnv = normalizeBaseUrl(configured);
  if (fromEnv != null) return fromEnv;

  if (environment == AppEnvironment.prod) return Env.prodBaseUrl;
  return platform == TargetPlatform.android ? 'http://10.0.2.2:4200' : 'http://localhost:4200';
}

/// Trims, adds `http://` when no scheme is given and drops trailing slashes.
/// Returns null for empty or unparsable input.
String? normalizeBaseUrl(String? raw) {
  var value = raw?.trim() ?? '';
  if (value.isEmpty) return null;
  if (!value.contains('://')) value = 'http://$value';
  while (value.endsWith('/')) {
    value = value.substring(0, value.length - 1);
  }
  final uri = Uri.tryParse(value);
  if (uri == null || uri.host.isEmpty || !(uri.scheme == 'http' || uri.scheme == 'https')) {
    return null;
  }
  return value;
}
