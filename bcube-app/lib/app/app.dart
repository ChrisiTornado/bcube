import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../features/bookings/application/booking_reminder_sync.dart';
import '../features/bookings/application/offline_access.dart';

import '../l10n/app_localizations.dart';
import 'account_language_sync.dart';
import 'app_messenger.dart';
import 'language.dart';
import 'localization.dart';
import 'router.dart';
import 'theme.dart';

class BcubeApp extends ConsumerWidget {
  const BcubeApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(bookingReminderSyncProvider);
    ref.watch(accountLanguageSyncProvider);
    ref.watch(offlineAccessSyncProvider);
    final locale = ref.watch(appLocaleProvider);
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      theme: buildBcubeTheme(),
      themeMode: ThemeMode.dark,
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: appLocalizationsDelegates,
      scaffoldMessengerKey: ref.watch(scaffoldMessengerKeyProvider),
      routerConfig: ref.watch(routerProvider),
    );
  }
}
