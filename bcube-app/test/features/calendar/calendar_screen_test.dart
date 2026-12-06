import 'package:app/core/models/booking.dart';
import 'package:app/core/models/studio.dart';
import 'package:app/core/session/session.dart';
import 'package:app/core/time/calendar_date.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/fakes.dart';
import '../../helpers/pump_app.dart';

const _studio = Studio(id: 1, smartlockId: 5, name: 'bcube Hauptbahnhof');

Booking _booking(int id, CalendarDate date, BookingStatus status, {int startHour = 12}) => Booking(
  id: id,
  studio: _studio,
  date: date,
  start: date.atMinutes(startHour * 60),
  end: date.atMinutes((startHour + 2) * 60),
  status: status,
  accessCode: '4711$id',
);

void main() {
  setUpAll(initAppForTests);

  late final bookings = [
    _booking(1, CalendarDate(2026, 12, 10), BookingStatus.confirmed, startHour: 16),
    _booking(2, CalendarDate(2026, 12, 10), BookingStatus.confirmed, startHour: 9),
    _booking(3, CalendarDate(2026, 12, 2), BookingStatus.done),
    _booking(4, CalendarDate(2026, 12, 20), BookingStatus.cancelled),
    _booking(5, CalendarDate(2026, 12, 21), BookingStatus.pending),
    _booking(6, CalendarDate(2027, 1, 5), BookingStatus.confirmed),
  ];

  Future<void> openCalendar(WidgetTester tester, {List<Booking>? existing}) async {
    final users = MockUserRepository();
    when(() => users.getUser(1, token: 't')).thenAnswer((_) async => testUser);
    await pumpApp(
      tester,
      await testOverrides(
        storage: InMemorySessionStorage(const Session(token: 't', user: testUser)),
        users: users,
        bookings: FakeBookingRepository(existing: existing ?? bookings),
        now: CalendarDate(2026, 12, 8).atMinutes(9 * 60),
      ),
    );
    // Phone width (as pumpApp), but tall enough for the month and its bookings without scrolling.
    tester.view.physicalSize = const Size(1170, 4800);
    await tester.tap(find.text('Kalender').last);
    await tester.pumpAndSettle();
  }

  // The cell (the selected day's name is also the heading below the month).
  Finder day(String label) => find.bySemanticsLabel(label).first;

  testWidgets('month: confirmed and done bookings by start; cancelled and pending left out', (tester) async {
    await openCalendar(tester);

    expect(find.text('Dezember 2026'), findsWidgets);
    expect(find.text('09:00 – 11:00 Uhr'), findsOneWidget);
    expect(find.text('16:00 – 18:00 Uhr'), findsOneWidget);
    expect(find.text('Abgeschlossen'), findsOneWidget);
    expect(find.text('Storniert'), findsNothing);
    expect(find.text('Ausstehend'), findsNothing);
    final starts = find.textContaining(RegExp(r'^\d\d:00 – ')).evaluate().map((e) => (e.widget as Text).data);
    expect(starts.first, '12:00 – 14:00 Uhr', reason: '02.12. first');
  });

  testWidgets('a day shows only its bookings; tapping it again shows the month', (tester) async {
    await openCalendar(tester);

    await tester.tap(day('Donnerstag, 10. Dezember 2026'));
    await tester.pumpAndSettle();
    expect(find.text('09:00 – 11:00 Uhr'), findsOneWidget);
    expect(find.text('12:00 – 14:00 Uhr'), findsNothing);

    await tester.tap(day('Montag, 07. Dezember 2026'));
    await tester.pumpAndSettle();
    expect(find.text('Für diesen Tag gibt es keine geplanten oder abgeschlossenen Cube-Sessions.'), findsOneWidget);

    await tester.tap(day('Montag, 07. Dezember 2026'));
    await tester.pumpAndSettle();
    expect(find.text('12:00 – 14:00 Uhr'), findsOneWidget, reason: 'month again');
  });

  testWidgets('next month; empty month message', (tester) async {
    await openCalendar(tester);
    await tester.tap(find.byTooltip('Nächster Monat'));
    await tester.pumpAndSettle();
    expect(find.text('Dienstag, 05. Jänner 2027'), findsOneWidget);

    await tester.tap(find.byTooltip('Nächster Monat'));
    await tester.pumpAndSettle();
    expect(find.text('In diesem Monat gibt es keine geplanten oder abgeschlossenen Cube-Sessions.'), findsOneWidget);
  });

  testWidgets('a booking opens its details inside the calendar tab', (tester) async {
    await openCalendar(tester);
    await tester.tap(find.text('09:00 – 11:00 Uhr'));
    await tester.pumpAndSettle();
    expect(find.text('Buchung #2'), findsOneWidget);
    expect(find.text('47112'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Buchung #2'), findsNothing);
    expect(find.text('Dezember 2026'), findsWidgets, reason: 'back on the calendar');
  });
}
