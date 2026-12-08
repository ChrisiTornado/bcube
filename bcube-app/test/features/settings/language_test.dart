import 'package:app/app/language.dart';
import 'package:app/core/session/session.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fakes.dart';
import '../../helpers/pump_app.dart';

void main() {
  setUpAll(initAppForTests);

  testWidgets('Einstellungen -> Sprache: English switches the whole app and is remembered', (tester) async {
    final storage = InMemorySessionStorage(const Session(token: 't', user: testUser));
    final overrides = await testOverrides(storage: storage);
    await pumpApp(tester, overrides);
    await tester.tap(find.text('Einstellungen').last);
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('Sprache'), 200, scrollable: find.byType(Scrollable).last);
    await tester.tap(find.text('Sprache'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();

    expect(find.text('Settings'), findsWidgets);
    expect(find.text('Language'), findsOneWidget);
    expect(find.text('Einstellungen'), findsNothing);
    expect(AppIntl.intlLocale, 'en_GB', reason: 'dates and prices follow');
  });

  testWidgets('English stored on the device: the app starts in English', (tester) async {
    final storage = InMemorySessionStorage(const Session(token: 't', user: testUser));
    await pumpApp(tester, await testOverrides(storage: storage, language: 'en'));
    expect(find.text('Cubes'), findsWidgets);
    expect(find.text('Bookings'), findsWidgets);
    expect(find.text('Buchungen'), findsNothing);
  });
}
