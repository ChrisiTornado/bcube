import 'package:app/app/routes.dart';
import 'package:app/core/models/user.dart';
import 'package:app/core/session/session.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const userSession = Session(
    token: 't',
    user: User(id: 1, email: 'u@b.at', role: UserRole.user),
  );
  const adminSession = Session(
    token: 't',
    user: User(id: 2, email: 'a@b.at', role: UserRole.admin),
  );

  String? go(AsyncValue<Session?> session, String location) => resolveRedirect(session: session, location: location);

  test('restoring: everything waits on the splash screen', () {
    const loading = AsyncLoading<Session?>();
    expect(go(loading, AppRoutes.studios), AppRoutes.splash);
    expect(go(loading, AppRoutes.splash), isNull);
  });

  test('signed out: only login is reachable', () {
    const signedOut = AsyncData<Session?>(null);
    expect(go(signedOut, AppRoutes.splash), AppRoutes.login);
    expect(go(signedOut, AppRoutes.bookings), AppRoutes.login);
    expect(go(signedOut, AppRoutes.adminUsers), AppRoutes.login);
    expect(go(signedOut, AppRoutes.login), isNull);
  });

  test('user: lands on studios and cannot open admin routes', () {
    const session = AsyncData<Session?>(userSession);
    expect(go(session, AppRoutes.login), AppRoutes.studios);
    expect(go(session, AppRoutes.splash), AppRoutes.studios);
    expect(go(session, AppRoutes.calendar), isNull);
    expect(go(session, AppRoutes.adminUsers), AppRoutes.studios);
  });

  test('admin: lands on admin studios and stays in the admin shell', () {
    const session = AsyncData<Session?>(adminSession);
    expect(go(session, AppRoutes.login), AppRoutes.adminStudios);
    expect(go(session, AppRoutes.adminUsers), isNull);
    expect(go(session, AppRoutes.bookings), AppRoutes.adminStudios);
  });

  test('isAdminLocation does not match look-alike paths', () {
    expect(AppRoutes.isAdminLocation('/admin'), isTrue);
    expect(AppRoutes.isAdminLocation('/admin/users'), isTrue);
    expect(AppRoutes.isAdminLocation('/administration'), isFalse);
  });
}
