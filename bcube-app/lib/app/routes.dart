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

  /// The code from the confirmation mail (e-mail sign-ups); "Später" leaves it for the settings.
  static const verifyEmail = '/verify-email';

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
  static String bookingCheckIn(int id) => '$bookings/$id/check-in';
  static String bookingCheckOut(int id) => '$bookings/$id/check-out';

  /// The same details, pushed inside the calendar tab.
  static String calendarBookingDetail(int id) => '$calendar/$id';

  /// The own profile (personal data, address, password), below the settings tab of either shell.
  static const profile = '$settings/profile';
  static const adminProfile = '$adminSettings/profile';
  static const address = '$settings/address';
  static const adminAddress = '$adminSettings/address';
  static const password = '$settings/password';
  static const adminPassword = '$adminSettings/password';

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
  static const adminIncidents = '$adminSettings/incidents';
  static const adminLocks = '$adminSettings/locks';
  static const adminAudit = '$adminSettings/audit';

  /// Saved cards and the invoice address, in both shells' settings.
  static const paymentMethods = '$settings/payment-methods';
  static const adminPaymentMethods = '$adminSettings/payment-methods';
  static const notifications = '$settings/notifications';

  /// The light profile of the cube ("Mein Cube"; web: /my-cube).
  static const myCube = '$settings/my-cube';
  static const adminNotifications = '$adminSettings/notifications';
  static String adminIncidentDetail(int id) => '$adminIncidents/$id';
  static String adminCalendarBookingDetail(int id) => '$adminCalendar/$id';

  /// Reachable without a session: login and everything below it.
  static bool isPublic(String location) => location == login || location.startsWith('$login/');

  /// What guests may browse, as on the web: cubes, their details, the map, and the bookings,
  /// calendar and settings tabs (which then ask them to sign in). Not the checkout, booking
  /// details, profile or payments.
  static bool isGuestAllowed(String location) =>
      const {studios, map, bookings, calendar, settings}.contains(location) ||
      RegExp(r'^/studios/\d+$').hasMatch(location);

  /// The login screen, returning to [location] after signing in.
  static String loginFrom(String location) => Uri(path: login, queryParameters: {'from': location}).toString();

  static String homeFor(UserRole role) => role == UserRole.admin ? adminStudios : studios;

  static bool isAdminLocation(String location) => location == adminPrefix || location.startsWith('$adminPrefix/');
}

/// Where the router must go instead of [location], or null to stay.
///
/// - while the session restores: the splash screen
/// - signed out (guest): public routes and what guests may browse ([AppRoutes.isGuestAllowed]);
///   splash goes to the cubes, everything else to the login
/// - signed in with an incomplete profile: only the complete-profile screen
/// - signed in: public routes and splash go to the cubes; each role stays in its own shell. The backend
///   enforces the roles anyway (`/api/admin/**` needs ROLE_ADMIN), this only keeps the UI tidy.
String? resolveRedirect({required AsyncValue<Session?> session, required String location, String? from}) {
  if (session.isLoading && !session.hasValue) {
    return location == AppRoutes.splash ? null : AppRoutes.splash;
  }

  final user = session.value?.user;
  final isPublic = AppRoutes.isPublic(location);

  if (user == null) {
    if (isPublic || AppRoutes.isGuestAllowed(location)) return null;
    // Guests start on the cubes; anything that needs an account goes through the login and back.
    if (location == AppRoutes.splash) return AppRoutes.studios;
    if (AppRoutes.isAdminLocation(location) || location == AppRoutes.completeProfile) return AppRoutes.login;
    return AppRoutes.loginFrom(location);
  }

  if (!user.isProfileComplete) {
    return location == AppRoutes.completeProfile ? null : AppRoutes.completeProfile;
  }

  final home = AppRoutes.homeFor(user.role);
  if (location == AppRoutes.verifyEmail) return null;
  // Right after signing in (or completing the profile): the code from the confirmation mail first,
  // as on the web. Not on every app start; the settings keep offering it.
  if (user.needsEmailVerification && (isPublic || location == AppRoutes.completeProfile)) {
    return AppRoutes.verifyEmail;
  }
  // After signing in always the cubes of the role (as on the web), not the page before the login.
  if (isPublic || location == AppRoutes.splash || location == AppRoutes.completeProfile) return home;
  if (user.isAdmin != AppRoutes.isAdminLocation(location)) return home;
  return null;
}
