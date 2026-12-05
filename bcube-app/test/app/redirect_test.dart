import 'package:app/app/routes.dart';
import 'package:app/core/session/session.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

void main() {
  const userSession = AsyncData<Session?>(Session(token: 't', user: testUser));
  const adminSession = AsyncData<Session?>(Session(token: 't', user: testAdmin));
  const incompleteSession = AsyncData<Session?>(Session(token: 't', user: googleUser));
  const signedOut = AsyncData<Session?>(null);

  String? go(AsyncValue<Session?> session, String location) => resolveRedirect(session: session, location: location);

  test('restoring: everything waits on the splash screen', () {
    const loading = AsyncLoading<Session?>();
    expect(go(loading, AppRoutes.studios), AppRoutes.splash);
    expect(go(loading, AppRoutes.splash), isNull);
  });

  test('signed out: login and its sub-screens are reachable, nothing else', () {
    for (final route in [
      AppRoutes.login,
      AppRoutes.register,
      AppRoutes.resetPassword,
      AppRoutes.resetCode,
      AppRoutes.resetNewPassword,
    ]) {
      expect(go(signedOut, route), isNull, reason: route);
    }
    expect(go(signedOut, AppRoutes.splash), AppRoutes.login);
    expect(go(signedOut, AppRoutes.bookings), AppRoutes.login);
    expect(go(signedOut, AppRoutes.adminUsers), AppRoutes.login);
    expect(go(signedOut, AppRoutes.completeProfile), AppRoutes.login);
  });

  test('user: lands on studios and cannot open admin or auth routes', () {
    expect(go(userSession, AppRoutes.login), AppRoutes.studios);
    expect(go(userSession, AppRoutes.register), AppRoutes.studios);
    expect(go(userSession, AppRoutes.splash), AppRoutes.studios);
    expect(go(userSession, AppRoutes.completeProfile), AppRoutes.studios);
    expect(go(userSession, AppRoutes.calendar), isNull);
    expect(go(userSession, AppRoutes.adminUsers), AppRoutes.studios);
  });

  test('admin: lands on admin studios and stays in the admin shell', () {
    expect(go(adminSession, AppRoutes.login), AppRoutes.adminStudios);
    expect(go(adminSession, AppRoutes.adminUsers), isNull);
    expect(go(adminSession, AppRoutes.bookings), AppRoutes.adminStudios);
  });

  test('incomplete profile: only the complete-profile screen', () {
    expect(go(incompleteSession, AppRoutes.completeProfile), isNull);
    expect(go(incompleteSession, AppRoutes.studios), AppRoutes.completeProfile);
    expect(go(incompleteSession, AppRoutes.login), AppRoutes.completeProfile);
    expect(go(incompleteSession, AppRoutes.splash), AppRoutes.completeProfile);
  });

  test('path helpers do not match look-alike paths', () {
    expect(AppRoutes.isAdminLocation('/admin'), isTrue);
    expect(AppRoutes.isAdminLocation('/admin/users'), isTrue);
    expect(AppRoutes.isAdminLocation('/administration'), isFalse);
    expect(AppRoutes.isPublic('/login/register'), isTrue);
    expect(AppRoutes.isPublic('/loginx'), isFalse);
  });
}
