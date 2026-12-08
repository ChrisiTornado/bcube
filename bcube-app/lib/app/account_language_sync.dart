import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/session/session_controller.dart';
import 'language.dart';

/// Keeps the app in the account's language: when the signed-in user (or its reloaded profile)
/// brings `de`/`en`, the app switches to it. Changed on the web, it follows here.
final accountLanguageSyncProvider = Provider<void>((ref) {
  ref.listen<String?>(sessionControllerProvider.select((session) => session.value?.user.language), (_, language) {
    if (language == 'de' || language == 'en') ref.read(languageControllerProvider.notifier).adopt(language!);
  }, fireImmediately: true);
});
