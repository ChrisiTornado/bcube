import 'package:app/core/config/api_base_url.dart';
import 'package:app/core/config/env.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('normalizeBaseUrl', () {
    test('adds http:// and drops trailing slashes', () {
      expect(normalizeBaseUrl(' 192.168.0.95:4200/ '), 'http://192.168.0.95:4200');
    });

    test('keeps https', () => expect(normalizeBaseUrl('https://bcube.at'), 'https://bcube.at'));

    test('rejects empty and non-http input', () {
      expect(normalizeBaseUrl(null), isNull);
      expect(normalizeBaseUrl('   '), isNull);
      expect(normalizeBaseUrl('ftp://bcube.at'), isNull);
      expect(normalizeBaseUrl('http://'), isNull);
    });
  });

  group('resolveApiBaseUrl', () {
    String resolve({
      String? override,
      String configured = '',
      AppEnvironment env = AppEnvironment.dev,
      TargetPlatform platform = TargetPlatform.iOS,
    }) => resolveApiBaseUrl(override: override, configured: configured, environment: env, platform: platform);

    test('override wins', () {
      expect(resolve(override: '10.0.0.5:4200', configured: 'https://bcube.at'), 'http://10.0.0.5:4200');
    });

    test(
      'then API_BASE_URL',
      () => expect(resolve(configured: 'https://staging.bcube.at/'), 'https://staging.bcube.at'),
    );

    test('prod default is bcube.at', () => expect(resolve(env: AppEnvironment.prod), 'https://bcube.at'));

    test('dev default: localhost on iOS, host loopback alias on the Android emulator', () {
      expect(resolve(), 'http://localhost:4200');
      expect(resolve(platform: TargetPlatform.android), 'http://10.0.2.2:4200');
    });
  });
}
