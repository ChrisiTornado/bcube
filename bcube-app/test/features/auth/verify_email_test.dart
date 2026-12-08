import 'package:app/app/routes.dart';
import 'package:app/core/models/user.dart';
import 'package:app/core/session/session.dart';
import 'package:app/features/light/data/light_profile.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/fakes.dart';
import '../../helpers/pump_app.dart';

/// The code for a new address, and the light profile's JSON (the sign-up code: auth_screens_test).
void main() {
  setUpAll(() {
    initAppForTests();
  });

  final changing = testUser.copyWith(pendingEmail: 'neu@example.com');

  test('the code screen: open without a session (sign-up), signed in only for a pending new address', () {
    expect(resolveRedirect(session: const AsyncData<Session?>(null), location: AppRoutes.verifyEmail), isNull);
    String? signedIn(User user) => resolveRedirect(
      session: AsyncData<Session?>(Session(token: 't', user: user)),
      location: AppRoutes.verifyEmail,
    );
    expect(signedIn(changing), isNull);
    expect(signedIn(testUser), AppRoutes.studios);
    // A signed-in account is never sent to the code: it has confirmed its address.
    expect(
      resolveRedirect(
        session: AsyncData<Session?>(Session(token: 't', user: changing)),
        location: AppRoutes.login,
      ),
      AppRoutes.studios,
    );
  });

  testWidgets('a new address from the profile counts once its code is entered', (tester) async {
    final users = MockUserRepository();
    final storage = InMemorySessionStorage(Session(token: 't', user: changing));
    when(() => users.getUser(changing.id, token: 't')).thenAnswer((_) async => changing);
    when(() => users.confirmEmailChange('123456'))
        .thenAnswer((_) async => testUser.copyWith(email: 'neu@example.com', pendingEmail: null));
    await pumpApp(tester, await testOverrides(storage: storage, users: users));
    GoRouter.of(tester.element(find.byType(Scaffold).first)).go(AppRoutes.verifyEmail);
    await tester.pumpAndSettle();

    expect(find.text('Neue E-Mail-Adresse bestätigen'), findsWidgets);
    expect(find.textContaining('neu@example.com'), findsWidgets);
    await tester.enterText(find.byType(TextField).first, '123456');
    await tester.pumpAndSettle();

    verify(() => users.confirmEmailChange('123456')).called(1);
    expect(storage.session?.user.email, 'neu@example.com');
    expect(storage.session?.user.pendingEmail, isNull);
    expect(find.text('Neue E-Mail-Adresse bestätigen'), findsNothing);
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
