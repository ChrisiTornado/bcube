import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/models/user.dart';
import '../core/session/session.dart';

abstract final class AppRoutes {
  static const splash = '/splash';
  static const login = '/login';

  // User shell - same paths as the web app's user dashboard.
  static const studios = '/studios';
  static const map = '/map';
  static const bookings = '/bookings';
  static const calendar = '/calendar';
  static const settings = '/settings';

  // Admin shell.
  static const adminPrefix = '/admin';
  static const adminStudios = '/admin/studios';
  static const adminUsers = '/admin/users';
  static const adminBookings = '/admin/bookings';
  static const adminCalendar = '/admin/calendar';
  static const adminSettings = '/admin/settings';

  /// Reachable without a session. Register and password reset join in phase 2.
  static const public = {login};

  static String homeFor(UserRole role) => role == UserRole.admin ? adminStudios : studios;

  static bool isAdminLocation(String location) => location == adminPrefix || location.startsWith('$adminPrefix/');
}

/// Where the router must go instead of [location], or null to stay.
///
/// - while the session restores: the splash screen
/// - signed out: only public routes, everything else goes to login
/// - signed in: public routes and splash go home; each role stays in its own shell. The backend
///   enforces the roles anyway (`/api/admin/**` needs ROLE_ADMIN), this only keeps the UI tidy.
String? resolveRedirect({required AsyncValue<Session?> session, required String location}) {
  if (session.isLoading && !session.hasValue) {
    return location == AppRoutes.splash ? null : AppRoutes.splash;
  }

  final user = session.value?.user;
  final isPublic = AppRoutes.public.contains(location);

  if (user == null) {
    return isPublic ? null : AppRoutes.login;
  }

  final home = AppRoutes.homeFor(user.role);
  if (isPublic || location == AppRoutes.splash) return home;
  if (user.isAdmin != AppRoutes.isAdminLocation(location)) return home;
  return null;
}
