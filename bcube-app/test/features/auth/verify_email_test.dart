import 'package:app/app/routes.dart';
import 'package:app/core/session/session.dart';
import 'package:app/features/light/data/light_profile.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/fakes.dart';
import '../../helpers/pump_app.dart';

/// E-mail confirmation after signing up, and the light profile's JSON.
void main() {
  setUpAll(() {
    initAppForTests();
  });

  final unverified = testUser.copyWith(emailVerified: false);

  test('after signing in, an unconfirmed address goes to the code first; not on every app start', () {
    final session = AsyncData<Session?>(Session(token: 't', user: unverified));
    String? go(String location) => resolveRedirect(session: session, location: location);
    expect(go(AppRoutes.login), AppRoutes.verifyEmail);
    expect(go(AppRoutes.register), AppRoutes.verifyEmail);
    expect(go(AppRoutes.verifyEmail), isNull);
    expect(go(AppRoutes.splash), AppRoutes.studios);
    expect(go(AppRoutes.studios), isNull, reason: '"Später" leads on to the cubes');
  });

  testWidgets('the code confirms the address and leads on to the cubes', (tester) async {
    final users = MockUserRepository();
    final storage = InMemorySessionStorage(Session(token: 't', user: unverified));
    when(() => users.getUser(unverified.id, token: 't')).thenAnswer((_) async => unverified);
    when(() => users.confirmEmail('123456')).thenAnswer((_) async => unverified.copyWith(emailVerified: true));
    await pumpApp(tester, await testOverrides(storage: storage, users: users));
    // Reached from the settings, which offer it as long as the address isn't confirmed.
    await tester.tap(find.text('Einstellungen').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('E-Mail-Adresse bestätigen'));
    await tester.pumpAndSettle();

    expect(find.text('E-Mail-Adresse bestätigen'), findsWidgets);
    await tester.enterText(find.byType(TextField).first, '123456');
    await tester.pumpAndSettle();

    verify(() => users.confirmEmail('123456')).called(1);
    expect(storage.session?.user.emailVerified, isTrue);
    expect(find.text('E-Mail-Adresse bestätigen'), findsNothing);
  });

  test('the light profile reads and writes the server JSON', () {
    final profile = LightProfile.fromJson({
      'brightness': 33,
      'mode': 'color',
      'colorTem': 3000,
      'color': {'r': 0, 'g': 20, 'b': 255},
      'scene': 'ocean',
    });
    expect(profile.mode, LightMode.color);
    expect(profile.scene, LightScene.ocean);
    expect(profile.toJson(), {
      'brightness': 33,
      'mode': 'color',
      'colorTem': 3000,
      'color': {'r': 0, 'g': 20, 'b': 255},
      'scene': 'ocean',
    });
    expect(LightProfile.fromJson({'mode': 'music'}).mode, LightMode.white, reason: 'unknown modes fall back');
  });
}
