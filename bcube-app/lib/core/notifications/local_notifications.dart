import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../app/localization.dart';
import '../../app/language.dart';
import '../../l10n/app_localizations.dart';
import '../time/vienna_time.dart';

/// A notification to show at [at]; [bookingId] is opened when it is tapped.
@immutable
class ScheduledReminder {
  const ScheduledReminder({
    required this.id,
    required this.bookingId,
    required this.at,
    required this.title,
    required this.body,
  });

  final int id;
  final int bookingId;
  final DateTime at;
  final String title;
  final String body;

  @override
  bool operator ==(Object other) =>
      other is ScheduledReminder &&
      other.id == id &&
      other.bookingId == bookingId &&
      other.at == at &&
      other.title == title &&
      other.body == body;

  @override
  int get hashCode => Object.hash(id, bookingId, at, title, body);

  @override
  String toString() => 'ScheduledReminder($id, booking $bookingId, $at, $title: $body)';
}

/// The phone's local notifications (booking reminders). Replaced in tests.
abstract interface class LocalNotifications {
  /// Sets the plugin up; [onTap] gets the booking id of a tapped reminder, also one that
  /// launched the app.
  Future<void> init({required void Function(int bookingId) onTap});

  /// Asks the user once (iOS, Android 13+). True when notifications may be shown.
  Future<bool> requestPermission();

  /// Replaces every scheduled reminder with [reminders].
  Future<void> replaceAll(List<ScheduledReminder> reminders);
}

class DeviceLocalNotifications implements LocalNotifications {
  DeviceLocalNotifications([FlutterLocalNotificationsPlugin? plugin])
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  Future<void>? _initialized;

  static const _channelId = 'booking_reminders';

  @override
  Future<void> init({required void Function(int bookingId) onTap}) => _initialized ??= _init(onTap);

  Future<void> _init(void Function(int bookingId) onTap) async {
    void open(String? payload) {
      final id = int.tryParse(payload ?? '');
      if (id != null) onTap(id);
    }

    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        // Permission is asked later, when there is something to remind of.
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: (response) => open(response.payload),
    );
    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp ?? false) open(launch!.notificationResponse?.payload);
  }

  @override
  Future<bool> requestPermission() async {
    final ios = _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
    if (ios != null) return await ios.requestPermissions(alert: true, sound: true) ?? false;
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if (android != null) return await android.requestNotificationsPermission() ?? false;
    return false;
  }

  @override
  Future<void> replaceAll(List<ScheduledReminder> reminders) async {
    await _initialized;
    await _plugin.cancelAll();
    if (reminders.isEmpty) return;
    final l10n = lookupAppLocalizations(AppIntl.isEnglish ? englishLocale : appLocale);
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    // Exact alarms only when Android allows them (Android 14+ asks the user); else a few minutes late.
    final exact = await android?.canScheduleExactNotifications() ?? true;
    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        l10n.reminderChannelName,
        channelDescription: l10n.reminderChannelDescription,
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: const DarwinNotificationDetails(),
    );
    for (final reminder in reminders) {
      await _plugin.zonedSchedule(
        id: reminder.id,
        scheduledDate: tz.TZDateTime.from(reminder.at, ViennaTime.location),
        notificationDetails: details,
        androidScheduleMode: exact
            ? AndroidScheduleMode.exactAllowWhileIdle
            : AndroidScheduleMode.inexactAllowWhileIdle,
        title: reminder.title,
        body: reminder.body,
        payload: '${reminder.bookingId}',
      );
    }
  }
}

final localNotificationsProvider = Provider<LocalNotifications>((_) => DeviceLocalNotifications());
