import 'package:app/core/models/studio.dart';
import 'package:app/core/network/api_exception.dart';
import 'package:app/core/session/session.dart';
import 'package:app/app/router.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/fakes.dart';
import '../../helpers/pump_app.dart';

const _hbf = Studio(
  id: 1,
  smartlockId: 5,
  name: 'bcube Hauptbahnhof',
  description: 'Am Bahnhof',
  street: 'Am Hauptbahnhof 1',
  plz: 1100,
  city: 'Wien',
  country: 'Österreich',
  latitude: 48.18,
  longitude: 16.37,
  hourlyRateCents: 2500,
  imageUrls: ['/i/0', '/i/1', '/i/2', '/i/3', '/i/4'],
);

void main() {
  setUpAll(initAppForTests);

  late FakeStudioRepository studios;
  late FakeAdminStudioRepository admin;

  Future<void> openStudios(WidgetTester tester, {FakeStudioImagePicker? picker}) async {
    studios = FakeStudioRepository(const [_hbf]);
    admin = FakeAdminStudioRepository(studios);
    final users = MockUserRepository();
    when(() => users.getUser(testAdmin.id, token: 't')).thenAnswer((_) async => testAdmin);
    await pumpApp(
      tester,
      await testOverrides(
        storage: InMemorySessionStorage(const Session(token: 't', user: testAdmin)),
        users: users,
        studios: studios,
        adminStudios: admin,
        imagePicker: picker,
      ),
    );
    // Phone width, tall enough for the whole form.
    tester.view.physicalSize = const Size(1170, 7200);
    await tester.pumpAndSettle();
  }

  /// flutter_map reports a tap only after the double-tap window has passed.
  Future<void> tapMap(WidgetTester tester) async {
    await tester.tapAt(tester.getCenter(find.byType(FlutterMap)) + const Offset(60, 0));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  }

  Future<void> enter(WidgetTester tester, String label, String text) =>
      tester.enterText(find.widgetWithText(TextFormField, label), text);

  testWidgets('create: needs exactly five images, sends the fields, lists the new cube', (tester) async {
    await openStudios(tester, picker: FakeStudioImagePicker(3));
    await tapButton(tester, 'Neuer Cube');

    await enter(tester, 'Name', 'bcube Westbahnhof');
    await enter(tester, 'Beschreibung', 'Neben dem Westbahnhof');
    await enter(tester, 'Preis pro Stunde in €', '19,90');
    await enter(tester, 'Smartlock-ID', '42');
    await enter(tester, 'Straße', 'Europaplatz 2');
    await enter(tester, 'Postleitzahl', '1150');
    expect(find.text('Wien'), findsOneWidget, reason: 'city and country prefilled');

    await tester.tap(find.text('Bilder hinzufügen'));
    await tester.pumpAndSettle();
    expect(find.text('3 von 5'), findsOneWidget);
    await tapButton(tester, 'Cube anlegen');
    expect(find.text('Bitte genau 5 Bilder auswählen.'), findsOneWidget);
    expect(admin.created, isEmpty);

    await tester.tap(find.text('Bilder hinzufügen'));
    await tester.pumpAndSettle();
    expect(find.text('5 von 5'), findsOneWidget, reason: 'capped at five');
    expect(find.text('Bilder hinzufügen'), findsNothing);
    await tapButton(tester, 'Cube anlegen');

    final created = admin.created.single;
    expect(created.imageCount, 5);
    expect(created.draft.toJson(), {
      'smartlockId': 42,
      'name': 'bcube Westbahnhof',
      'description': 'Neben dem Westbahnhof',
      'street': 'Europaplatz 2',
      'plz': 1150,
      'city': 'Wien',
      'country': 'Österreich',
      'hourlyRateCents': 1990,
      'capacity': 0,
      'sizeSqm': 0,
      'houseRules': '',
      'accessInstructions': '',
      'equipment': <Object>[],
    });
    expect(find.text('Cube angelegt.'), findsOneWidget);
    expect(find.text('bcube Westbahnhof'), findsOneWidget, reason: 'back on the reloaded list');
  });

  testWidgets('edit: unchanged gallery is not sent; coordinates shown', (tester) async {
    await openStudios(tester);
    await tester.tap(find.text('bcube Hauptbahnhof'));
    await tester.pumpAndSettle();

    expect(find.text('Cube bearbeiten'), findsOneWidget);
    expect(find.text('Koordinaten: 48.18000, 16.37000'), findsOneWidget);
    expect(find.text('25,00'), findsOneWidget);

    await enter(tester, 'Preis pro Stunde in €', '30');
    await tapButton(tester, 'Speichern');
    expect(admin.updated.single.imageCount, isNull);
    expect(admin.updated.single.draft.hourlyRateCents, 3000);
    expect(admin.downloaded, isEmpty);
    expect(find.text('Cube gespeichert.'), findsOneWidget);
  });

  testWidgets('edit: replacing an image sends the whole gallery, stored ones downloaded', (tester) async {
    await openStudios(tester);
    await tester.tap(find.text('bcube Hauptbahnhof'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Bild entfernen').at(2));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Nach vorne').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bilder hinzufügen'));
    await tester.pumpAndSettle();
    await tapButton(tester, 'Speichern');

    expect(admin.updated.single.imageCount, 5);
    expect(admin.downloaded, ['/i/1', '/i/0', '/i/3', '/i/4'], reason: 'in the new order');
  });

  testWidgets('delete: confirms, removes, back on the list; errors shown', (tester) async {
    await openStudios(tester);
    await tester.tap(find.text('bcube Hauptbahnhof'));
    await tester.pumpAndSettle();

    admin.deleteError = const ApiException(
      ApiErrorKind.server,
      serverMessage: 'Buchungen konnten nicht storniert werden',
    );
    await tapButton(tester, 'Cube löschen');
    expect(find.textContaining('bezahlte erstattet'), findsOneWidget);
    await tester.tap(find.text('Cube löschen').last);
    await tester.pumpAndSettle();
    expect(find.text('Buchungen konnten nicht storniert werden'), findsOneWidget);

    admin.deleteError = null;
    await tapButton(tester, 'Cube löschen');
    await tester.tap(find.text('Cube löschen').last);
    await tester.pumpAndSettle();
    expect(admin.deleted, [1]);
    expect(find.text('Cube gelöscht.'), findsOneWidget);
    expect(find.text('bcube Hauptbahnhof'), findsNothing);
  });

  testWidgets('deactivate: sent with the save, tagged in the list', (tester) async {
    await openStudios(tester);
    await tester.tap(find.text('bcube Hauptbahnhof'));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(SwitchListTile, 'Buchbar'));
    await tester.pumpAndSettle();
    await tapButton(tester, 'Speichern');
    expect(admin.updated.single.draft.isActive, isFalse);
    expect(admin.updated.single.draft.latitude, isNull, reason: 'pin not moved');

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Inaktiv'), findsOneWidget);
  });

  testWidgets('pin: a tap on the map moves it and sends it; reset goes back to the address', (tester) async {
    await openStudios(tester);
    await tester.tap(find.text('bcube Hauptbahnhof'));
    await tester.pumpAndSettle();
    expect(find.text('Koordinaten: 48.18000, 16.37000'), findsOneWidget);

    await tapMap(tester);
    expect(find.text('Pin von Hand gesetzt.'), findsOneWidget);
    expect(find.text('Koordinaten: 48.18000, 16.37000'), findsNothing);

    await tester.tap(find.text('Aus Adresse bestimmen'));
    await tester.pumpAndSettle();
    expect(find.text('Koordinaten: 48.18000, 16.37000'), findsOneWidget);

    await tapMap(tester);
    await tapButton(tester, 'Speichern');
    final draft = admin.updated.single.draft;
    expect(draft.latitude, closeTo(48.18, 0.001));
    expect(draft.longitude, greaterThan(16.37), reason: 'tapped east of the pin');
  });

  testWidgets('visitors: an inactive cube is not listed and cannot be booked', (tester) async {
    final studios = FakeStudioRepository([_hbf.copyWith(isActive: false)]);
    final users = MockUserRepository();
    when(() => users.getUser(testUser.id, token: 't')).thenAnswer((_) async => testUser);
    await pumpApp(
      tester,
      await testOverrides(
        storage: InMemorySessionStorage(const Session(token: 't', user: testUser)),
        users: users,
        studios: studios,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('bcube Hauptbahnhof'), findsNothing);

    // Opened directly (e.g. from an older booking): details, but no booking.
    final container = ProviderScope.containerOf(tester.element(find.byType(MaterialApp)));
    container.read(routerProvider).go('/studios/1');
    await tester.pumpAndSettle();
    expect(find.text('Dieser Cube kann gerade nicht gebucht werden.'), findsOneWidget);
    expect(find.text('Weiter'), findsNothing);
  });
}
