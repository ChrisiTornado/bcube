import 'dart:ui' show PlatformDispatcher;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/config/api_base_url.dart';
import 'localization.dart';

/// The languages bcube speaks; [system] follows the device (German devices German, others English).
enum AppLanguage { system, de, en }

/// The language in effect, for code outside the widget tree (number and date formats, the
/// Accept-Language header to the backend). Kept in step by [appLocaleProvider].
abstract final class AppIntl {
  static String languageCode = 'de';

  /// Locale for `intl` (dates, numbers): Austrian German or British English (24 h, day first).
  static String get intlLocale => languageCode == 'en' ? 'en_GB' : 'de_AT';

  static bool get isEnglish => languageCode == 'en';
}

/// The choice in Einstellungen -> Sprache, stored on the device.
class LanguageController extends Notifier<AppLanguage> {
  static const _key = 'bcube.language';

  @override
  AppLanguage build() {
    final stored = ref.watch(sharedPreferencesProvider).getString(_key);
    return AppLanguage.values.firstWhere((language) => language.name == stored, orElse: () => AppLanguage.system);
  }

  Future<void> set(AppLanguage language) async {
    final prefs = ref.read(sharedPreferencesProvider);
    if (language == AppLanguage.system) {
      await prefs.remove(_key);
    } else {
      await prefs.setString(_key, language.name);
    }
    state = language;
  }

  /// The account's language ([code] `de`/`en`) wins after signing in; stays on "system" when
  /// that already gives the same language.
  Future<void> adopt(String code) async {
    if (languageCodeOf(state) == code) return;
    await set(code == 'en' ? AppLanguage.en : AppLanguage.de);
  }
}

/// `de` or `en`: what [language] shows on this device.
String languageCodeOf(AppLanguage language) => switch (language) {
  AppLanguage.de => 'de',
  AppLanguage.en => 'en',
  AppLanguage.system => PlatformDispatcher.instance.locale.languageCode == 'de' ? 'de' : 'en',
};

final languageControllerProvider = NotifierProvider<LanguageController, AppLanguage>(LanguageController.new);

/// The locale the app shows; also updates [AppIntl].
final appLocaleProvider = Provider<Locale>((ref) {
  final code = languageCodeOf(ref.watch(languageControllerProvider));
  AppIntl.languageCode = code;
  return code == 'en' ? englishLocale : appLocale;
});
