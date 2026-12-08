import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/language.dart';
import '../../../app/router.dart';
import '../../../app/routes.dart';
import '../../../core/config/api_base_url.dart';
import '../../../core/notifications/local_notifications.dart';
import '../../../core/rules/rules.dart';
import '../../../core/session/session_controller.dart';
import '../../../core/time/clock.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/booking_reminders.dart';
import 'booking_providers.dart';

/// "Erinnerungen" in the settings: on by default, stored on the device.
class RemindersEnabled extends Notifier<bool> {
  static const _key = 'reminders.enabled';

  @override
  bool build() => ref.watch(sharedPreferencesProvider).getBool(_key) ?? true;

  Future<void> set(bool enabled) async {
    state = enabled;
    await ref.read(sharedPreferencesProvider).setBool(_key, enabled);
  }
}

final remindersEnabledProvider = NotifierProvider<RemindersEnabled, bool>(RemindersEnabled.new);

/// False once the user said no to notifications (shown under the toggle).
final remindersPermissionDeniedProvider = NotifierProvider<_Flag, bool>(_Flag.new);

class _Flag extends Notifier<bool> {
  @override
  bool build() => false;

  // ignore: use_setters_to_change_properties
  void set(bool value) => state = value;
}

/// Keeps the phone's reminders in step with the signed-in customer's bookings and the rules:
/// rescheduled whenever the bookings are reloaded (booking, storno, check-in, check-out). Asks
/// for the notification permission the first time there is something to remind of. Tapping a
/// reminder opens the booking. Admins get none. Watched by the app root.
final bookingReminderSyncProvider = Provider<void>((ref) {
  final notifications = ref.watch(localNotificationsProvider);
  unawaited(notifications.init(onTap: (bookingId) => ref.read(routerProvider).go(AppRoutes.bookingDetail(bookingId))));

  final user = ref.watch(sessionControllerProvider.select((session) => session.value?.user));
  final enabled = ref.watch(remindersEnabledProvider);
  if (user == null || user.isAdmin || !enabled) {
    unawaited(notifications.replaceAll(const []));
    return;
  }
  final bookings = ref.watch(calendarBookingsProvider).value;
  final policy = ref.watch(bookingPolicyProvider).value;
  if (bookings == null || policy == null) return; // keep what is scheduled until both are loaded
  final reminders = plannedReminders(
    bookings,
    policy,
    ref.read(clockProvider)(),
    lookupAppLocalizations(ref.watch(appLocaleProvider)),
  );
  unawaited(_apply(ref, notifications, reminders));
});

const _askedKey = 'reminders.permissionAsked';

Future<void> _apply(Ref ref, LocalNotifications notifications, List<ScheduledReminder> reminders) async {
  if (reminders.isNotEmpty) {
    final prefs = ref.read(sharedPreferencesProvider);
    if (!(prefs.getBool(_askedKey) ?? false)) {
      await prefs.setBool(_askedKey, true);
      final granted = await notifications.requestPermission();
      if (ref.mounted) ref.read(remindersPermissionDeniedProvider.notifier).set(!granted);
    }
  }
  await notifications.replaceAll(reminders);
}
