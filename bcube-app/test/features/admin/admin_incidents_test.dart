import 'package:app/core/models/incident.dart';
import 'package:app/core/session/session.dart';
import 'package:app/core/time/calendar_date.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/fakes.dart';
import '../../helpers/pump_app.dart';

void main() {
  setUpAll(initAppForTests);

  late final lamp = Incident(
    id: 5,
    bookingId: 77,
    studioId: 1,
    studioName: 'bcube Hauptbahnhof',
    userId: 3,
    customerName: 'Eva Zett',
    customerEmail: 'eva@bcube.at',
    atCheckOut: false,
    description: 'Lampe über dem Spiegel kaputt',
    status: IncidentStatus.open,
    createdAt: CalendarDate(2026, 12, 7).atMinutes(11 * 60 + 50),
    bookingStart: CalendarDate(2026, 12, 7).atMinutes(12 * 60),
    bookingEnd: CalendarDate(2026, 12, 7).atMinutes(14 * 60),
    imageCount: 1,
    photos: [FakePhotoPicker.png],
    previousBooking: PreviousBooking(
      bookingId: 76,
      customerName: 'Max Muster',
      start: CalendarDate(2026, 12, 7).atMinutes(9 * 60),
      end: CalendarDate(2026, 12, 7).atMinutes(11 * 60),
      checkedOutAt: CalendarDate(2026, 12, 7).atMinutes(10 * 60 + 55),
    ),
  );
  late final towel = Incident(
    id: 4,
    bookingId: 60,
    studioId: 1,
    studioName: 'bcube Prater',
    userId: 3,
    customerName: 'Eva Zett',
    atCheckOut: true,
    description: 'Handtücher fehlen',
    status: IncidentStatus.resolved,
    createdAt: CalendarDate(2026, 12, 1).atMinutes(18 * 60),
  );

  Future<void> openIncidents(WidgetTester tester, FakeAdminIncidentRepository incidents) async {
    final users = MockUserRepository();
    when(() => users.getUser(any(), token: any(named: 'token'))).thenAnswer((_) async => testAdmin);
    await pumpApp(
      tester,
      await testOverrides(
        storage: InMemorySessionStorage(const Session(token: 't', user: testAdmin)),
        users: users,
        adminIncidents: incidents,
        now: CalendarDate(2026, 12, 8).atMinutes(9 * 60),
      ),
    );
    tester.view.physicalSize = const Size(1170, 4800);
    await tester.tap(find.text('Einstellungen').last);
    await tester.pumpAndSettle();
    expect(find.text('1 offene Meldung'), findsOneWidget);
    await tester.tap(find.text('Meldungen'));
    await tester.pumpAndSettle();
  }

  testWidgets('list: open ones by default, the filter shows the others', (tester) async {
    await openIncidents(tester, FakeAdminIncidentRepository([lamp, towel]));

    expect(find.text('bcube Hauptbahnhof'), findsOneWidget);
    expect(find.text('Lampe über dem Spiegel kaputt'), findsOneWidget);
    expect(find.text('Eva Zett · 1 Foto'), findsOneWidget);
    expect(find.text('Handtücher fehlen'), findsNothing);

    await tester.ensureVisible(find.widgetWithText(ChoiceChip, 'Alle'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Alle'));
    await tester.pumpAndSettle();
    expect(find.text('Handtücher fehlen'), findsOneWidget);
  });

  testWidgets('details: photo, previous booking; marking it resolved', (tester) async {
    final incidents = FakeAdminIncidentRepository([lamp, towel]);
    await openIncidents(tester, incidents);
    await tester.tap(find.text('Lampe über dem Spiegel kaputt'));
    await tester.pumpAndSettle();

    expect(find.text('Meldung #5'), findsOneWidget);
    expect(find.bySemanticsLabel('Foto 1'), findsOneWidget);
    expect(find.text('Max Muster'), findsOneWidget);
    expect(find.text('Ausgecheckt um 10:55 Uhr'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Erledigt'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Lampe getauscht');
    await tapButton(tester, 'Speichern');

    expect(incidents.updates.single, (id: 5, status: IncidentStatus.resolved, note: 'Lampe getauscht'));
    expect(find.text('Meldung gespeichert'), findsOneWidget);
  });
}
