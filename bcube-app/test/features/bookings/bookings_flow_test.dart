import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:app/core/bookings/booking_repository.dart';
import 'package:app/features/bookings/application/offline_access.dart';
import 'package:app/core/models/booking.dart';
import 'package:app/core/models/payment.dart';
import 'package:app/core/models/studio.dart';
import 'package:app/core/network/api_exception.dart';
import 'package:app/core/session/session.dart';
import 'package:app/core/time/calendar_date.dart';
import 'package:app/shared/format/formatters.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/fakes.dart';
import '../../helpers/pump_app.dart';

/// The details page's own scroll (the selectable code has a small one inside, found after it).
final _pageScroll = find.byType(Scrollable).first;

const _studio = Studio(id: 1, smartlockId: 5, name: 'bcube Hauptbahnhof', street: 'Am Hbf 1', plz: 1100, city: 'Wien');

Booking _booking(int id, CalendarDate date, BookingStatus status, {Studio? studio = _studio, String? code}) => Booking(
  id: id,
  studio: studio,
  date: date,
  start: date.atMinutes(12 * 60),
  end: date.atMinutes(15 * 60),
  status: status,
  accessCode: code,
  accessCodeValidFrom: code == null ? null : date.atMinutes(12 * 60),
  accessCodeValidUntil: code == null ? null : date.atMinutes(15 * 60),
);

final _upcoming = _booking(77, CalendarDate(2026, 12, 10), BookingStatus.confirmed, code: '482913');
final _tomorrow = _booking(78, CalendarDate(2026, 12, 9), BookingStatus.confirmed, code: '111222');
final _past = _booking(70, CalendarDate(2026, 11, 20), BookingStatus.done, code: '000999');
final _cancelled = _booking(69, CalendarDate(2026, 11, 18), BookingStatus.cancelled, code: '555666', studio: null);

final _paid = Payment(
  id: 10,
  bookingId: 77,
  status: PaymentStatus.succeeded,
  finalAmountCents: 4500,
  studioName: 'bcube Hauptbahnhof',
  bookingDate: CalendarDate(2026, 12, 10),
  invoiceNumber: 'BC-2026-0001',
);

void main() {
  setUpAll(initAppForTests);

  // Tuesday 08.12., 09:00 Vienna: before every upcoming booking.
  late final now = CalendarDate(2026, 12, 8).atMinutes(9 * 60);

  Future<void> openBookings(
    WidgetTester tester, {
    required FakeBookingRepository bookings,
    FakePaymentRepository? payments,
    FakeInvoiceSharer? sharer,
    DateTime? at,
    FakePhotoPicker? photos,
  }) async {
    final users = MockUserRepository();
    when(() => users.getUser(1, token: 't')).thenAnswer((_) async => testUser);
    await pumpApp(
      tester,
      await testOverrides(
        storage: InMemorySessionStorage(const Session(token: 't', user: testUser)),
        users: users,
        studios: FakeStudioRepository(const [_studio]),
        bookings: bookings,
        payments: payments,
        invoiceSharer: sharer,
        now: at ?? now,
        photos: photos,
      ),
    );
    await tester.tap(find.text('Buchungen').last);
    await tester.pumpAndSettle();
  }

  Future<void> openDetail(WidgetTester tester, String date) async {
    await tester.tap(find.text(date));
    await tester.pumpAndSettle();
  }

  testWidgets('list: cube, day, time and status; a deleted cube is named so', (tester) async {
    await openBookings(tester, bookings: FakeBookingRepository(existing: [_upcoming, _past, _cancelled]));

    expect(find.text('Donnerstag, 10. Dezember 2026'), findsOneWidget);
    expect(find.text('12:00 – 15:00 Uhr'), findsNWidgets(3));
    expect(find.text('Bestätigt'), findsOneWidget);
    expect(find.text('Abgeschlossen'), findsOneWidget);
    expect(find.text('Storniert'), findsOneWidget);
    expect(find.text('Cube gelöscht'), findsOneWidget);
  });

  testWidgets('no bookings: empty state leads to the cubes', (tester) async {
    await openBookings(tester, bookings: FakeBookingRepository());
    expect(find.text('Noch keine Buchungen'), findsOneWidget);

    await tapButton(tester, 'Cubes ansehen');
    expect(find.text('bcube Hauptbahnhof'), findsOneWidget);
  });

  testWidgets('details: access code (copyable), address, amount and invoice', (tester) async {
    final clipboard = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') clipboard.add((call.arguments as Map)['text'] as String);
      return null;
    });
    final sharer = FakeInvoiceSharer();
    await openBookings(
      tester,
      bookings: FakeBookingRepository(existing: [_upcoming]),
      payments: FakePaymentRepository(byBooking: {77: _paid}),
      sharer: sharer,
    );
    await openDetail(tester, 'Donnerstag, 10. Dezember 2026');

    expect(find.text('Buchung #77'), findsOneWidget);
    expect(find.text('482913'), findsOneWidget);
    expect(find.text('Gültig von 10.12.2026, 12:00 bis 10.12.2026, 15:00'), findsOneWidget);
    await tester.tap(find.byTooltip('Code kopieren'));
    await tester.pumpAndSettle();
    expect(clipboard, ['482913']);
    expect(find.text('Zutrittscode kopiert'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Am Hbf 1, 1100 Wien'), 200, scrollable: _pageScroll);
    expect(find.text('Am Hbf 1, 1100 Wien'), findsOneWidget);
    expect(find.text(formatEuro(4500)), findsOneWidget);
    expect(find.text('Bezahlt'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Rechnung'), 200, scrollable: _pageScroll);
    await tapButton(tester, 'Rechnung');
    expect(sharer.shared.single.fileName, contains('BC-2026-0001'));
  });

  testWidgets('details of past or cancelled bookings: no cancel; cancelled hides the code', (tester) async {
    await openBookings(tester, bookings: FakeBookingRepository(existing: [_past, _cancelled]));

    await openDetail(tester, 'Freitag, 20. November 2026');
    expect(find.text('000999'), findsOneWidget, reason: 'done bookings keep their code');
    expect(find.bySemanticsLabel('Buchung stornieren'), findsNothing);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await openDetail(tester, 'Mittwoch, 18. November 2026');
    expect(find.text('555666'), findsNothing);
    expect(find.bySemanticsLabel('Buchung stornieren'), findsNothing);
  });

  testWidgets('cancel paid booking > 24 h ahead: full refund announced; cancelled everywhere', (tester) async {
    final bookings = FakeBookingRepository(existing: [_upcoming]);
    await openBookings(
      tester,
      bookings: bookings,
      payments: FakePaymentRepository(byBooking: {77: _paid}),
    );
    await openDetail(tester, 'Donnerstag, 10. Dezember 2026');

    await tester.scrollUntilVisible(find.text('Buchung stornieren'), 200, scrollable: _pageScroll);
    await tapButton(tester, 'Buchung stornieren');
    expect(find.text('Buchung stornieren?'), findsOneWidget);
    expect(find.textContaining('100 % der Zahlung werden automatisch erstattet.'), findsOneWidget);

    await tester.tap(find.text('Stornieren'));
    await tester.pumpAndSettle();
    expect(bookings.cancelled, [77]);
    expect(find.text('Buchung storniert'), findsOneWidget, reason: "the backend's message");
    expect(find.text('Storniert'), findsOneWidget);
    expect(find.text('482913'), findsNothing);
    expect(find.bySemanticsLabel('Buchung stornieren'), findsNothing);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Storniert'), findsOneWidget, reason: 'the list was reloaded');
  });

  testWidgets('cancel paid booking < 48 h ahead: half refund; "Behalten" keeps it', (tester) async {
    final bookings = FakeBookingRepository(existing: [_tomorrow]);
    await openBookings(
      tester,
      bookings: bookings,
      payments: FakePaymentRepository(byBooking: {78: _paid}),
      at: CalendarDate(2026, 12, 8).atMinutes(6 * 60), // 30 h before
    );
    await openDetail(tester, 'Mittwoch, 09. Dezember 2026');
    await tester.scrollUntilVisible(find.text('Buchung stornieren'), 200, scrollable: _pageScroll);
    await tapButton(tester, 'Buchung stornieren');
    expect(find.textContaining('50 % der Zahlung werden automatisch erstattet.'), findsOneWidget);

    await tester.tap(find.text('Behalten'));
    await tester.pumpAndSettle();
    expect(bookings.cancelled, isEmpty);
    expect(find.bySemanticsLabel('Buchung stornieren'), findsOneWidget, reason: 'still cancellable');
  });

  testWidgets('free booking: no refund line; a backend refusal is shown', (tester) async {
    final bookings = FakeBookingRepository(
      existing: [_upcoming],
      cancelError: const ApiException(ApiErrorKind.badRequest, serverMessage: 'Buchung hat bereits gestartet'),
    );
    await openBookings(tester, bookings: bookings);
    await openDetail(tester, 'Donnerstag, 10. Dezember 2026');
    await tester.scrollUntilVisible(find.text('Buchung stornieren'), 200, scrollable: _pageScroll);
    await tapButton(tester, 'Buchung stornieren');
    expect(find.textContaining('erstattet.'), findsNothing);

    await tester.tap(find.text('Stornieren'));
    await tester.pumpAndSettle();
    expect(find.text('Buchung hat bereits gestartet'), findsOneWidget);
    expect(find.bySemanticsLabel('Buchung stornieren'), findsOneWidget, reason: 'unchanged');
  });

  testWidgets('several cubes: filter chips limit the list', (tester) async {
    const west = Studio(id: 2, smartlockId: 6, name: 'bcube Westbahnhof');
    final atWest = _booking(80, CalendarDate(2026, 12, 12), BookingStatus.confirmed, studio: west);
    final users = MockUserRepository();
    when(() => users.getUser(1, token: 't')).thenAnswer((_) async => testUser);
    await pumpApp(
      tester,
      await testOverrides(
        storage: InMemorySessionStorage(const Session(token: 't', user: testUser)),
        users: users,
        studios: FakeStudioRepository(const [_studio, west]),
        bookings: FakeBookingRepository(existing: [_upcoming, atWest]),
        now: now,
      ),
    );
    await tester.tap(find.text('Buchungen').last);
    await tester.pumpAndSettle();
    expect(find.text('Donnerstag, 10. Dezember 2026'), findsOneWidget);
    expect(find.text('Samstag, 12. Dezember 2026'), findsOneWidget);

    // The chip row scrolls sideways.
    final chips = find.byWidgetPredicate(
      (widget) => widget is Scrollable && widget.axisDirection == AxisDirection.right,
    );
    await tester.scrollUntilVisible(find.widgetWithText(ChoiceChip, 'bcube Westbahnhof'), 100, scrollable: chips);
    await tester.ensureVisible(find.widgetWithText(ChoiceChip, 'bcube Westbahnhof'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'bcube Westbahnhof'));
    await tester.pumpAndSettle();
    expect(find.text('Donnerstag, 10. Dezember 2026'), findsNothing);
    expect(find.text('Samstag, 12. Dezember 2026'), findsOneWidget);

    await tester.scrollUntilVisible(find.widgetWithText(ChoiceChip, 'Alle Cubes'), -100, scrollable: chips);
    await tester.ensureVisible(find.widgetWithText(ChoiceChip, 'Alle Cubes'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Alle Cubes'));
    await tester.pumpAndSettle();
    expect(find.text('Donnerstag, 10. Dezember 2026'), findsOneWidget);
  });

  testWidgets('a single cube: no filter shown', (tester) async {
    await openBookings(tester, bookings: FakeBookingRepository(existing: [_upcoming]));
    expect(find.byType(ChoiceChip), findsNothing);
  });

  group('check-in and check-out', () {
    /// The report screen's button (below the fold of its list; the screen title has the same text).
    Future<void> submitOn(WidgetTester tester, String label) async {
      final button = find.descendant(of: find.byType(ListView), matching: find.text(label));
      await tester.scrollUntilVisible(button, 200, scrollable: _pageScroll);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
    }

    // 10.12., 12:00–15:00; the check-in opens at 11:45.
    late final noCode = _booking(77, CalendarDate(2026, 12, 10), BookingStatus.confirmed);

    // The same once the code was entered at the door: the details offer the check-in.
    late final atDoor = Booking(
      id: 77,
      studio: _studio,
      date: noCode.date,
      start: noCode.start,
      end: noCode.end,
      status: BookingStatus.confirmed,
      doorEntryAt: noCode.start,
    );

    testWidgets('code entered at the door: the check-in covers the app until it is sent', (tester) async {
      final bookings = FakeBookingRepository(existing: [atDoor])
        ..dueVisit = const DueVisit(bookingId: 77, checkOut: false, studioName: 'bcube Hauptbahnhof');
      await openBookings(tester, bookings: bookings, at: CalendarDate(2026, 12, 10).atMinutes(12 * 60));

      expect(find.text('Ist im Cube alles in Ordnung?'), findsOneWidget);
      expect(find.byType(NavigationBar).hitTestable(), findsNothing, reason: 'covered');
      expect(find.byType(BackButton), findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Ist im Cube alles in Ordnung?'), findsOneWidget, reason: 'back does not close it');

      await tester.tap(find.bySemanticsLabel(RegExp('^Alles in Ordnung')));
      await tester.pumpAndSettle();
      bookings.dueVisit = null;
      await submitOn(tester, 'Einchecken');

      expect((bookings.visits.single.id, bookings.visits.single.checkOut), (77, false));
      expect(find.text('Ist im Cube alles in Ordnung?'), findsNothing);
    });

    testWidgets('before the window: when it opens, no code yet', (tester) async {
      await openBookings(
        tester,
        bookings: FakeBookingRepository(existing: [noCode]),
        at: CalendarDate(2026, 12, 10).atMinutes(11 * 60),
      );
      await openDetail(tester, 'Donnerstag, 10. Dezember 2026');

      expect(find.text('Einchecken ab 11:45 Uhr'), findsOneWidget);
      expect(find.textContaining('Den Zutrittscode bekommst du'), findsOneWidget);
      expect(find.bySemanticsLabel('Einchecken'), findsNothing);
    });

    testWidgets('reporting a problem checks in and shows the code; no storno afterwards', (tester) async {
      final bookings = FakeBookingRepository(existing: [atDoor]);
      final picker = FakePhotoPicker();
      await openBookings(
        tester,
        bookings: bookings,
        at: CalendarDate(2026, 12, 10).atMinutes(11 * 60 + 50),
        photos: picker,
      );
      await openDetail(tester, 'Donnerstag, 10. Dezember 2026');

      await tester.scrollUntilVisible(find.bySemanticsLabel('Einchecken'), 200, scrollable: _pageScroll);
      await tapButton(tester, 'Einchecken');
      expect(find.text('Ist im Cube alles in Ordnung?'), findsOneWidget);

      // Neither answer chosen: asked to choose, nothing sent.
      await tapButton(tester, 'Einchecken');
      expect(find.text('Bitte wähle aus, ob alles in Ordnung ist.'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel(RegExp('^Problem melden')));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Foto hinzufügen'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Foto aufnehmen'));
      await tester.pumpAndSettle();
      expect(find.text('FOTOS (1 VON 3)'), findsOneWidget);

      await submitOn(tester, 'Einchecken');
      debugPrint(
        'SEM: ${find.bySemanticsLabel('Einchecken').evaluate().length} TEXTS: ${find.byType(Text).evaluate().map((e) => (e.widget as Text).data).join(' | ')}',
      );
      expect(find.text('Bitte beschreibe das Problem.'), findsOneWidget);
      expect(bookings.visits, isEmpty);

      await tester.enterText(find.byType(TextFormField), 'Lampe kaputt');
      await submitOn(tester, 'Einchecken');

      final visit = bookings.visits.single;
      expect(
        (visit.id, visit.checkOut, visit.report.issue, visit.report.description),
        (77, false, true, 'Lampe kaputt'),
      );
      expect(visit.report.images, hasLength(1));
      expect(find.text('482913'), findsOneWidget, reason: 'back on the details, now with the code');
      expect(find.bySemanticsLabel('Auschecken'), findsOneWidget);
      expect(find.bySemanticsLabel('Buchung stornieren'), findsNothing);
    });

    testWidgets('no signal at the door: checks in on the phone, keeps showing the code, sends it later', (
      tester,
    ) async {
      // The app got the code shortly before (offlineAccessCode) and keeps it.
      final soon = Booking(
        id: 77,
        studio: _studio,
        date: noCode.date,
        start: noCode.start,
        end: noCode.end,
        status: BookingStatus.confirmed,
        offlineAccessCode: '482913',
        doorEntryAt: noCode.start,
      );
      final bookings = FakeBookingRepository(existing: [soon]);
      await openBookings(tester, bookings: bookings, at: CalendarDate(2026, 12, 10).atMinutes(11 * 60 + 50));
      expect(find.textContaining('dein Zutritt ist auf dem Handy'), findsOneWidget, reason: 'kept by the sync');
      await openDetail(tester, 'Donnerstag, 10. Dezember 2026');
      expect(find.text('482913'), findsOneWidget, reason: 'shown from an hour before the start');

      bookings.visitError = const ApiException(ApiErrorKind.network);
      await tester.scrollUntilVisible(find.bySemanticsLabel('Einchecken'), 200, scrollable: _pageScroll);
      await tapButton(tester, 'Einchecken');
      await tester.tap(find.bySemanticsLabel(RegExp('^Alles in Ordnung')));
      await tester.pumpAndSettle();
      await submitOn(tester, 'Einchecken');

      expect(find.textContaining('Eingecheckt, auch ohne Netz'), findsOneWidget);
      expect(find.text('482913'), findsOneWidget, reason: 'the code from the phone');
      // At the top of the page, which the code card pushed out of view.
      await tester.scrollUntilVisible(find.textContaining('Noch nicht gesendet'), -200, scrollable: _pageScroll);
      expect(find.textContaining('Noch nicht gesendet'), findsOneWidget);

      // Signal again: the check-in goes out with the time it happened.
      bookings.visitError = null;
      final container = ProviderScope.containerOf(tester.element(find.byType(MaterialApp)));
      expect(await container.read(offlineAccessProvider.notifier).flush(), 1);
      final sent = bookings.storedVisits.last; // earlier tries failed without signal
      expect((sent.id, sent.checkOut, sent.report['condition']), (77, false, 'OK'));
      expect(sent.report['reportedAt'], CalendarDate(2026, 12, 10).atMinutes(11 * 60 + 50).toUtc().toIso8601String());
      expect(container.read(offlineAccessProvider).value!.pending, isEmpty);
    });

    testWidgets('paid, but Nuki was unreachable: the code is announced, not missing silently', (tester) async {
      final pending = Booking(
        id: 77,
        studio: _studio,
        date: noCode.date,
        start: noCode.start,
        end: noCode.end,
        status: BookingStatus.confirmed,
        accessCodePending: true,
      );
      await openBookings(
        tester,
        bookings: FakeBookingRepository(existing: [pending]),
        at: CalendarDate(2026, 12, 10).atMinutes(9 * 60),
      );
      await openDetail(tester, 'Donnerstag, 10. Dezember 2026');

      expect(find.text('Dein Türcode wird gerade erstellt'), findsOneWidget);
    });

    testWidgets('check-out with everything fine', (tester) async {
      final checkedIn = noCode.copyWith(checkedInAt: noCode.start, accessCode: '482913');
      final bookings = FakeBookingRepository(existing: [checkedIn]);
      await openBookings(tester, bookings: bookings, at: CalendarDate(2026, 12, 10).atMinutes(14 * 60));
      await openDetail(tester, 'Donnerstag, 10. Dezember 2026');

      await tester.scrollUntilVisible(find.bySemanticsLabel('Auschecken'), 200, scrollable: _pageScroll);
      await tapButton(tester, 'Auschecken');
      await tester.tap(find.bySemanticsLabel(RegExp('^Alles in Ordnung')));
      await tester.pumpAndSettle();
      await tapButton(tester, 'Auschecken');

      expect(bookings.visits.single.checkOut, isTrue);
      expect(bookings.visits.single.report.issue, isFalse);
      expect(find.text('Ausgecheckt. Viel Spaß im Cube!'), findsOneWidget);
      expect(find.bySemanticsLabel('Auschecken'), findsNothing);
    });
  });
}
