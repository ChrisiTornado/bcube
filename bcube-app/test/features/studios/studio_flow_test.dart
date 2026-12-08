import 'package:app/core/models/booking.dart';
import 'package:app/core/models/studio.dart';
import 'package:app/core/network/api_exception.dart';
import 'package:app/core/session/session.dart';
import 'package:app/core/time/calendar_date.dart';
import 'package:app/shared/format/formatters.dart';
import 'package:app/shared/widgets/markdown_text.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/fakes.dart';
import '../../helpers/pump_app.dart';

const _studio = Studio(
  id: 1,
  smartlockId: 5,
  name: 'bcube Hauptbahnhof',
  description: 'Unser **Flaggschiff**\n\n- Yoga-Bereich\n- Sauna',
  street: 'Alfred-Adler-Straße 55',
  plz: 1100,
  city: 'Wien',
  hourlyRateCents: 1500,
);

void main() {
  setUpAll(initAppForTests);

  final today = CalendarDate(2026, 12, 8);
  late final now = today.atMinutes(9 * 60); // Tuesday 09:00 in Vienna
  final thursday = CalendarDate(2026, 12, 10);

  late InMemorySessionStorage storage;
  setUp(() => storage = InMemorySessionStorage()..session = const Session(token: 't', user: testUser));

  Future<void> start(
    WidgetTester tester,
    FakeBookingRepository bookings, {
    List<Studio> studios = const [_studio],
  }) async {
    final users = MockUserRepository();
    when(() => users.getUser(1, token: 't')).thenAnswer((_) async => testUser);
    await pumpApp(
      tester,
      await testOverrides(
        storage: storage,
        users: users,
        studios: FakeStudioRepository(studios),
        bookings: bookings,
        now: now,
      ),
    );
  }

  Future<void> openStudio(WidgetTester tester) async {
    await tester.tap(find.text('bcube Hauptbahnhof'));
    await tester.pumpAndSettle();
  }

  Future<void> scrollTo(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(finder, 200, scrollable: find.byType(Scrollable).last);
    await tester.pumpAndSettle();
  }

  /// Taps [time] in the open time sheet, scrolling it fully into view first.
  Future<void> pickTime(WidgetTester tester, String time, {bool up = false}) async {
    final item = find.text(time);
    await tester.scrollUntilVisible(item, up ? -100 : 100, scrollable: find.byType(Scrollable).last);
    await tester.ensureVisible(item);
    await tester.pumpAndSettle();
    await tester.tap(item, warnIfMissed: false);
    await tester.pumpAndSettle();
  }

  testWidgets('detail: room facts and equipment by category; customers see no access instructions', (tester) async {
    await start(
      tester,
      FakeBookingRepository(),
      studios: [
        _studio.copyWith(
          capacity: 4,
          sizeSqm: 18,
          houseRules: 'Keine Getränke am Pult.',
          equipment: const [
            EquipmentItem(category: 'MONITORING', name: 'Genelec 8030'),
            EquipmentItem(category: 'MICROPHONE', name: 'Neumann U87'),
            EquipmentItem(category: 'MICROPHONE', name: 'Shure SM7B'),
          ],
        ),
      ],
    );
    await openStudio(tester);

    await scrollTo(tester, find.text('Bis 4 Personen'));
    expect(find.text('Bis 4 Personen'), findsOneWidget);
    expect(find.text('18 m²'), findsOneWidget);
    await scrollTo(tester, find.text('Hausregeln'));
    expect(find.text('Ausstattung'), findsOneWidget);
    // In the rules' order: microphones first, though listed second.
    final microphones = tester.getTopLeft(find.text('Mikrofone')).dy;
    expect(microphones, lessThan(tester.getTopLeft(find.text('Abhöre')).dy));
    expect(find.text('• Neumann U87'), findsOneWidget);
    expect(find.text('Keine Getränke am Pult.'), findsOneWidget);
    expect(find.text('Zugang'), findsNothing);
  });

  testWidgets('list -> detail -> default 12:00–15:00 today -> checkout -> confirmed', (tester) async {
    final bookings = FakeBookingRepository();
    await start(tester, bookings);

    expect(find.text('${formatEuro(1500)} / Std.'), findsOneWidget);
    await openStudio(tester);

    expect(find.text('Über den Cube'), findsOneWidget);
    expect(find.textContaining('Flaggschiff'), findsOneWidget);
    await scrollTo(tester, find.text('Weiter'));
    expect(find.text('Dezember 2026'), findsOneWidget);
    expect(find.text('An diesem Tag ist noch alles frei.'), findsOneWidget);
    expect(find.bySemanticsLabel('Von 12:00'), findsOneWidget);
    expect(find.bySemanticsLabel('Bis 15:00'), findsOneWidget);
    expect(find.text('3 Std. · ${formatEuro(4500)}'), findsOneWidget);

    await tapButton(tester, 'Weiter');
    expect(find.text('Buchung prüfen'), findsOneWidget);
    expect(find.text('Dienstag, 08. Dezember 2026'), findsOneWidget);
    expect(find.text('12:00 – 15:00'), findsOneWidget);
    expect(find.text(formatEuro(4500)), findsOneWidget);

    await tapButton(tester, 'Zahlungspflichtig buchen');
    expect(bookings.created.single, (studioId: 1, date: today, start: 12 * 60, end: 15 * 60));
    expect(find.text('bcube Hauptbahnhof erfolgreich gebucht'), findsOneWidget);
    expect(find.text('Buchung prüfen'), findsNothing, reason: 'now on the bookings tab');
  });

  testWidgets('a day with a booking: taken times shown and blocked in the picker', (tester) async {
    final bookings = FakeBookingRepository(
      slots: {
        1: [
          BookedSlot(
            date: thursday,
            start: thursday.atMinutes(12 * 60),
            end: thursday.atMinutes(14 * 60),
            status: BookingStatus.confirmed,
          ),
        ],
      },
    );
    await start(tester, bookings);
    await openStudio(tester);
    await scrollTo(tester, find.text('Weiter'));

    await tester.tap(find.bySemanticsLabel('Donnerstag, 10. Dezember 2026'));
    await tester.pumpAndSettle();
    // The booking with its 15-minute breaks.
    expect(find.text('11:45 – 14:15'), findsOneWidget);
    expect(find.text('Inklusive 15 Minuten Pause vor und nach jeder Buchung.'), findsOneWidget);
    // 12:00–15:00 is taken, so the next three free hours are suggested (after the break).
    expect(find.bySemanticsLabel('Von 14:15'), findsOneWidget);
    expect(find.bySemanticsLabel('Bis 17:15'), findsOneWidget);

    // Start at 11:00: the end may not pass the break before the booking at 12:00.
    await tester.tap(find.bySemanticsLabel('Von 14:15'));
    await tester.pumpAndSettle();
    await pickTime(tester, '11:00', up: true);
    expect(find.bySemanticsLabel('Bis 11:45'), findsOneWidget);

    // A taken end cannot be chosen.
    await tester.tap(find.bySemanticsLabel('Bis 11:45'));
    await tester.pumpAndSettle();
    await pickTime(tester, '13:00');
    expect(find.text('Bis wählen'), findsOneWidget, reason: 'sheet stays open');
  });

  testWidgets('the backend refuses (slot just taken): its message, no navigation', (tester) async {
    final bookings = FakeBookingRepository(
      createError: const ApiException(
        ApiErrorKind.badRequest,
        serverMessage: 'Der gewählte Zeitraum überschneidet sich mit einer bestehenden Buchung',
      ),
    );
    await start(tester, bookings);
    await openStudio(tester);
    await scrollTo(tester, find.text('Weiter'));
    await tapButton(tester, 'Weiter');
    await tapButton(tester, 'Zahlungspflichtig buchen');

    expect(find.text('Der gewählte Zeitraum überschneidet sich mit einer bestehenden Buchung'), findsOneWidget);
    expect(find.text('Buchung prüfen'), findsOneWidget);
  });

  testWidgets('no studios: empty state', (tester) async {
    await start(tester, FakeBookingRepository(), studios: const []);
    expect(find.text('Noch keine Cubes'), findsOneWidget);
  });

  testWidgets('paging: next page loads the next studios', (tester) async {
    final studios = [for (var i = 1; i <= 12; i++) _studio.copyWith(id: i, name: 'Cube $i')];
    final repository = FakeStudioRepository(studios);
    final users = MockUserRepository();
    when(() => users.getUser(1, token: 't')).thenAnswer((_) async => testUser);
    await pumpApp(tester, await testOverrides(storage: storage, users: users, studios: repository, now: now));

    expect(find.text('Seite 1 von 2'), findsNothing, reason: 'footer is below the cards');
    await scrollTo(tester, find.text('Seite 1 von 2'));
    await tapButton(tester, 'Weiter');
    expect(repository.requestedPages, [0, 1]);
    expect(find.text('Cube 11'), findsOneWidget);
  });

  group('helpers', () {
    test('Markdown subset like the web pipe', () {
      final blocks = parseMarkdownBlocks('Eins\nzwei\n\n- a\n* b\n\nDrei');
      expect(blocks.map((b) => b.runtimeType), [MarkdownParagraph, MarkdownList, MarkdownParagraph]);
      expect((blocks[1] as MarkdownList).items, ['a', 'b']);
      expect(parseMarkdownInline('ein **fettes** und _kursives_ Wort'), [
        (text: 'ein ', bold: false, italic: false),
        (text: 'fettes', bold: true, italic: false),
        (text: ' und ', bold: false, italic: false),
        (text: 'kursives', bold: false, italic: true),
        (text: ' Wort', bold: false, italic: false),
      ]);
    });

    test('money, duration and price', () {
      expect(formatEuro(4500), '€\u00a045,00', reason: 'non-breaking space keeps € with the amount');
      expect(priceCents(1500, 90), 2250);
      expect(priceCents(1999, 15), 500, reason: 'rounded to the cent');
    });
  });
}
