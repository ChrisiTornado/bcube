import 'package:app/core/models/studio.dart';
import 'package:app/core/network/api_exception.dart';
import 'package:app/core/session/session.dart';
import 'package:app/features/map/presentation/map_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/fakes.dart';
import '../../helpers/pump_app.dart';

const _hbf = Studio(id: 1, smartlockId: 5, name: 'bcube Hauptbahnhof', latitude: 48.185, longitude: 16.376);
// A few hundred metres apart: flutter_map only builds markers in view.
const _west = Studio(id: 2, smartlockId: 6, name: 'bcube Westbahnhof', latitude: 48.186, longitude: 16.374);
const _nowhere = Studio(id: 3, smartlockId: 7, name: 'bcube ohne Standort');

void main() {
  setUpAll(initAppForTests);

  Future<void> openMap(WidgetTester tester, FakeStudioRepository studios) async {
    final users = MockUserRepository();
    when(() => users.getUser(1, token: 't')).thenAnswer((_) async => testUser);
    await pumpApp(
      tester,
      await testOverrides(
        storage: InMemorySessionStorage(const Session(token: 't', user: testUser)),
        users: users,
        studios: studios,
      ),
    );
    await tester.tap(find.text('Karte').last);
    await tester.pumpAndSettle();
  }

  Finder marker(int studioId) => find.byKey(ValueKey('map-marker-$studioId'));
  bool isSelected(WidgetTester tester, int studioId) => tester.widget<StudioMarker>(marker(studioId)).selected;

  testWidgets('a marker per cube with a location; the first is selected in the carousel', (tester) async {
    await openMap(tester, FakeStudioRepository(const [_hbf, _west, _nowhere]));

    expect(marker(1), findsOneWidget);
    expect(marker(2), findsOneWidget);
    expect(find.text('bcube ohne Standort'), findsNothing);
    expect(find.bySemanticsLabel('bcube ohne Standort'), findsNothing);
    expect(isSelected(tester, 1), isTrue);
    expect(find.textContaining('© OpenStreetMap'), findsOneWidget, reason: 'tile attribution');
  });

  testWidgets('tapping a marker brings its card; swiping selects the marker', (tester) async {
    await openMap(tester, FakeStudioRepository(const [_hbf, _west]));

    await tester.tap(marker(2));
    await tester.pumpAndSettle();
    expect(isSelected(tester, 2), isTrue);
    expect(isSelected(tester, 1), isFalse);

    await tester.fling(find.byType(PageView), const Offset(400, 0), 1000);
    await tester.pumpAndSettle();
    expect(isSelected(tester, 1), isTrue);
  });

  testWidgets('a card opens the cube in the Cubes tab', (tester) async {
    await openMap(tester, FakeStudioRepository(const [_hbf, _west]));
    await tester.tap(find.text('bcube Hauptbahnhof'));
    await tester.pumpAndSettle();
    expect(find.text('Termin wählen'), findsOneWidget, reason: "the cube's page");
  });

  testWidgets('loading fails: message and retry', (tester) async {
    final studios = FakeStudioRepository(const [_hbf])..allError = const ApiException(ApiErrorKind.network);
    await openMap(tester, studios);
    expect(find.text('Cubes konnten nicht geladen werden'), findsOneWidget);

    studios.allError = null;
    await tapButton(tester, 'Erneut versuchen');
    expect(marker(1), findsOneWidget);
  });

  testWidgets('no cube with a location: empty state', (tester) async {
    await openMap(tester, FakeStudioRepository(const [_nowhere]));
    expect(find.text('Noch keine Cubes auf der Karte'), findsOneWidget);
  });
}
