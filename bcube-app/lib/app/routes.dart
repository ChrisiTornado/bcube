import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/models/user.dart';
import '../core/session/session.dart';

abstract final class AppRoutes {
  static const splash = '/splash';

  // Signed out. Nested under /login so the back button walks the flow (login -> reset -> code).
  static const login = '/login';
  static const register = '/login/register';
  static const resetPassword = '/login/reset-password';
  static const resetCode = '/login/reset-password/code';
  static const resetNewPassword = '/login/reset-password/code/new';

  /// Signed in, but Google left out required profile fields (see User.isProfileComplete).
  static const completeProfile = '/complete-profile';

  // User shell - same paths as the web app's user dashboard.
  static const studios = '/studios';
  static const map = '/map';
  static const bookings = '/bookings';
  static const calendar = '/calendar';
  static const settings = '/settings';

  /// Below the studios tab, so back returns to the list.
  static String studioDetail(int id) => '$studios/$id';
  static String studioCheckout(int id) => '$studios/$id/book';

  static String bookingDetail(int id) => '$bookings/$id';

  /// The same details, pushed inside the calendar tab.
  static String calendarBookingDetail(int id) => '$calendar/$id';

  /// Below the settings tab (users only; the admin overview of all payments is phase 6).
  static const payments = '$settings/payments';

  /// The own profile, below the settings tab of either shell.
  static const profile = '$settings/profile';
  static const adminProfile = '$adminSettings/profile';
  static const password = '$profile/password';
  static const adminPassword = '$adminProfile/password';

  // Admin shell.
  static const adminPrefix = '/admin';
  static const adminStudios = '/admin/studios';
  static const adminUsers = '/admin/users';
  static const adminBookings = '/admin/bookings';
  static const adminCalendar = '/admin/calendar';
  static const adminSettings = '/admin/settings';

  static String adminBookingDetail(int id) => '$adminBookings/$id';
  static String adminStudioDetail(int id) => '$adminStudios/$id';
  static const adminStudioNew = '$adminStudios/new';
  static String adminUserDetail(int id) => '$adminUsers/$id';
  static String adminUserPayments(int id) => '$adminUsers/$id/payments';
  static const adminVouchers = '$adminSettings/vouchers';
  static const adminVoucherNew = '$adminVouchers/new';
  static String adminCalendarBookingDetail(int id) => '$adminCalendar/$id';

  /// Reachable without a session: login and everything below it.
  static bool isPublic(String location) => location == login || location.startsWith('$login/');

  static String homeFor(UserRole role) => role == UserRole.admin ? adminStudios : studios;

  static bool isAdminLocation(String location) => location == adminPrefix || location.startsWith('$adminPrefix/');
}

/// Where the router must go instead of [location], or null to stay.
///
/// - while the session restores: the splash screen
/// - signed out: only public routes, everything else goes to login
/// - signed in with an incomplete profile: only the complete-profile screen
/// - signed in: public routes and splash go home; each role stays in its own shell. The backend
///   enforces the roles anyway (`/api/admin/**` needs ROLE_ADMIN), this only keeps the UI tidy.
String? resolveRedirect({required AsyncValue<Session?> session, required String location}) {
  if (session.isLoading && !session.hasValue) {
    return location == AppRoutes.splash ? null : AppRoutes.splash;
  }

  final user = session.value?.user;
  final isPublic = AppRoutes.isPublic(location);

  if (user == null) {
    return isPublic ? null : AppRoutes.login;
  }

  if (!user.isProfileComplete) {
    return location == AppRoutes.completeProfile ? null : AppRoutes.completeProfile;
  }

  final home = AppRoutes.homeFor(user.role);
  if (isPublic || location == AppRoutes.splash || location == AppRoutes.completeProfile) return home;
  if (user.isAdmin != AppRoutes.isAdminLocation(location)) return home;
  return null;
}
