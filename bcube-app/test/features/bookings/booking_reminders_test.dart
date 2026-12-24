import 'package:app/app/localization.dart';
import 'package:app/core/models/booking.dart';
import 'package:app/core/models/studio.dart';
import 'package:app/core/session/session.dart';
import 'package:app/core/time/calendar_date.dart';
import 'package:app/features/bookings/domain/booking_reminders.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/fakes.dart';
import '../../helpers/pump_app.dart';

const _studio = Studio(id: 1, smartlockId: 5, name: 'bcube Hauptbahnhof', street: 'Am Hbf 1', plz: 1100, city: 'Wien');

void main() {
  setUpAll(initAppForTests);
  final l10n = lookupAppLocalizations(appLocale);

  // 10.12., 12:00–14:00 Vienna.
  late final day = CalendarDate(2026, 12, 10);
  Booking booking({
    int id = 7,
    BookingStatus status = BookingStatus.confirmed,
    DateTime? checkedIn,
    DateTime? checkedOut,
  }) => Booking(
    id: id,
    studio: _studio,
    date: day,
    start: day.atMinutes(12 * 60),
    end: day.atMinutes(14 * 60),
    status: status,
    checkedInAt: checkedIn,
    checkedOutAt: checkedOut,
  );

  group('plannedReminders', () {
    test('60 min before the start, 30/15/5 before the end, with times and cube', () {
      final reminders = plannedReminders([booking()], testBookingPolicy, day.atMinutes(9 * 60), l10n);

      expect(
        [for (final r in reminders) r.at],
        [day.atMinutes(11 * 60), day.atMinutes(13 * 60 + 30), day.atMinutes(13 * 60 + 45), day.atMinutes(13 * 60 + 55)],
      );
      expect([for (final r in reminders) r.id], [70, 71, 72, 73]);
      expect(
        reminders.first.body,
        'Deine Session im bcube Hauptbahnhof beginnt um 12:00 Uhr. Gib deinen Code an der Tür ein und checke ein. Viel Spaß beim Spielen!',
      );
      expect(reminders[1].title, 'Noch 30 Minuten');
      expect(
        reminders[1].body,
        'Deine Session im bcube Hauptbahnhof endet um 14:00 Uhr. Zeit für den letzten Take, dann bitte auschecken. 🎤',
      );
    });

    test('nothing in the past; no start reminder once checked in; none after check-out', () {
      final now = day.atMinutes(13 * 60 + 40);
      expect(
        [
          for (final r in plannedReminders([booking()], testBookingPolicy, now, l10n)) r.id,
        ],
        [72, 73],
      );
      final checkedIn = booking(checkedIn: day.atMinutes(11 * 60 + 50));
      expect(plannedReminders([checkedIn], testBookingPolicy, day.atMinutes(9 * 60), l10n).map((r) => r.id), [
        71,
        72,
        73,
      ]);
      final out = booking(
        status: BookingStatus.done,
        checkedIn: day.atMinutes(12 * 60),
        checkedOut: day.atMinutes(13 * 60),
      );
      expect(plannedReminders([out], testBookingPolicy, day.atMinutes(9 * 60), l10n), isEmpty);
    });

    test('pending and cancelled bookings get none', () {
      final bookings = [booking(status: BookingStatus.pending), booking(id: 8, status: BookingStatus.cancelled)];
      expect(plannedReminders(bookings, testBookingPolicy, day.atMinutes(9 * 60), l10n), isEmpty);
    });
  });

  group('sync', () {
    Future<FakeLocalNotifications> signIn(WidgetTester tester, List<Booking> bookings, {bool grant = true}) async {
      final notifications = FakeLocalNotifications(grant: grant);
      final users = MockUserRepository();
      when(() => users.getUser(1, token: 't')).thenAnswer((_) async => testUser);
      await pumpApp(
        tester,
        await testOverrides(
          storage: InMemorySessionStorage(const Session(token: 't', user: testUser)),
          users: users,
          studios: FakeStudioRepository(const [_studio]),
          bookings: FakeBookingRepository(existing: bookings),
          notifications: notifications,
          now: day.atMinutes(9 * 60),
        ),
      );
      await tester.pumpAndSettle();
      return notifications;
    }

    testWidgets('schedules the bookings, asks once; a tap opens the booking', (tester) async {
      final notifications = await signIn(tester, [booking()]);

      expect(notifications.permissionRequests, 1);
      expect(notifications.scheduled, hasLength(4));

      notifications.onTap!(7);
      await tester.pumpAndSettle();
      expect(find.text('Buchung #7'), findsOneWidget);
    });

    testWidgets('notifications: turning reminders off clears them; a refusal is explained', (tester) async {
      final notifications = await signIn(tester, [booking()], grant: false);
      await tester.tap(find.text('Einstellungen').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Benachrichtigungen'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Mitteilungen sind für bcube ausgeschaltet'), findsOneWidget);

      await tester.tap(find.byType(SwitchListTile).first);
      await tester.pumpAndSettle();
      expect(notifications.scheduled, isEmpty);
    });

    testWidgets('no bookings: no permission prompt', (tester) async {
      final notifications = await signIn(tester, const []);
      expect(notifications.permissionRequests, 0);
      expect(notifications.scheduled, isEmpty);
    });
  });
}
