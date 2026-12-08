import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/session/session_controller.dart';
import '../features/account/presentation/payment_methods_screen.dart';
import '../features/admin/audit/presentation/admin_audit_screen.dart';
import '../features/admin/locks/presentation/admin_locks_screen.dart';
import '../features/auth/presentation/complete_profile_screen.dart';
import '../features/auth/presentation/login_screen.dart';
import '../features/auth/presentation/register_screen.dart';
import '../features/auth/presentation/reset_password_screens.dart';
import '../features/admin/users/presentation/admin_user_screen.dart';
import '../features/admin/studios/presentation/admin_studio_screen.dart';
import '../features/admin/users/presentation/admin_user_payments_screen.dart';
import '../features/admin/users/presentation/admin_users_screen.dart';
import '../features/admin/vouchers/presentation/admin_voucher_form_screen.dart';
import '../features/admin/vouchers/presentation/admin_vouchers_screen.dart';
import '../features/admin/incidents/presentation/admin_incident_detail_screen.dart';
import '../features/admin/incidents/presentation/admin_incidents_screen.dart';
import '../features/bookings/presentation/booking_detail_screen.dart';
import '../features/bookings/presentation/condition_report_screen.dart';
import '../features/bookings/presentation/bookings_screen.dart';
import '../features/calendar/presentation/calendar_screen.dart';
import '../features/map/presentation/map_screen.dart';
import '../features/profile/presentation/change_password_screen.dart';
import '../features/profile/presentation/profile_screen.dart';
import '../features/settings/notifications_screen.dart';
import '../features/auth/presentation/verify_email_screen.dart';
import '../features/light/presentation/my_cube_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/studios/presentation/booking_checkout_screen.dart';
import '../features/studios/presentation/studio_detail_screen.dart';
import '../features/studios/presentation/studios_screen.dart';
import '../features/shell/app_shell.dart';
import '../features/shell/splash_screen.dart';
import 'app_tab.dart';
import 'routes.dart';

final routerProvider = Provider<GoRouter>((ref) {
  // Re-run the redirect whenever the session changes (login, logout, token rejected).
  final refresh = ValueNotifier<int>(0);
  ref.listen(sessionControllerProvider, (_, _) => refresh.value++);

  final router = GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: refresh,
    debugLogDiagnostics: kDebugMode,
    redirect: (context, state) => resolveRedirect(
      session: ref.read(sessionControllerProvider),
      location: state.matchedLocation,
      from: state.uri.queryParameters['from'],
    ),
    routes: [
      GoRoute(path: AppRoutes.splash, pageBuilder: (_, state) => _rootPage(state, const SplashScreen())),
      GoRoute(
        path: AppRoutes.login,
        pageBuilder: (_, state) => _rootPage(state, const LoginScreen()),
        routes: [
          GoRoute(
            path: _child(AppRoutes.register, of: AppRoutes.login),
            builder: (_, _) => const RegisterScreen(),
          ),
          GoRoute(
            path: _child(AppRoutes.resetPassword, of: AppRoutes.login),
            builder: (_, _) => const ResetEmailScreen(),
            routes: [
              GoRoute(
                path: _child(AppRoutes.resetCode, of: AppRoutes.resetPassword),
                builder: (_, _) => const ResetCodeScreen(),
                routes: [
                  GoRoute(
                    path: _child(AppRoutes.resetNewPassword, of: AppRoutes.resetCode),
                    builder: (_, _) => const ResetNewPasswordScreen(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
      GoRoute(path: AppRoutes.verifyEmail, pageBuilder: (_, state) => _rootPage(state, const VerifyEmailScreen())),
      GoRoute(
        path: AppRoutes.completeProfile,
        pageBuilder: (_, state) => _rootPage(state, const CompleteProfileScreen()),
      ),
      _shell(AppTab.userTabs),
      _shell(AppTab.adminTabs),
    ],
  );

  ref.onDispose(() {
    router.dispose();
    refresh.dispose();
  });
  return router;
});

/// Relative path of a nested route, derived from the full paths in AppRoutes so they stay the
/// single source of truth (e.g. '/login/register' under '/login' -> 'register').
String _child(String path, {required String of}) {
  assert(path.startsWith('$of/'), '$path is not below $of');
  return path.substring(of.length + 1);
}

/// Splash, login, complete-profile and the shells replace each other (sign-in, logout, restore):
/// a short fade, not the platform push, which would slide the next one in from the right as if it
/// could be popped. Sub-screens (register, reset steps, details) keep the push and back swipe.
Page<void> _rootPage(GoRouterState state, Widget child) => CustomTransitionPage<void>(
  key: state.pageKey,
  child: child,
  transitionDuration: const Duration(milliseconds: 200),
  reverseTransitionDuration: const Duration(milliseconds: 200),
  transitionsBuilder: (_, animation, _, child) => FadeTransition(opacity: animation, child: child),
);

/// One tab bar with a separate navigation stack per tab (like SwiftUI TabView + NavigationStack).
StatefulShellRoute _shell(List<AppTab> tabs) {
  return StatefulShellRoute.indexedStack(
    pageBuilder: (context, state, navigationShell) =>
        _rootPage(state, AppShell(navigationShell: navigationShell, tabs: tabs)),
    branches: [
      for (final tab in tabs)
        StatefulShellBranch(
          routes: [GoRoute(path: tab.path, builder: (_, _) => _screenFor(tab), routes: _childRoutesFor(tab))],
        ),
    ],
  );
}

Widget _screenFor(AppTab tab) => switch (tab) {
  AppTab.studios => const StudiosScreen(),
  AppTab.bookings => const BookingsScreen(),
  AppTab.calendar => const CalendarScreen(),
  AppTab.adminStudios => const StudiosScreen(admin: true),
  AppTab.adminBookings => const BookingsScreen(admin: true),
  AppTab.adminUsers => const AdminUsersScreen(),
  AppTab.adminCalendar => const CalendarScreen(admin: true),
  AppTab.map => const MapScreen(),
  AppTab.settings || AppTab.adminSettings => const SettingsScreen(),
};

/// Screens pushed inside a tab. Paths are relative to the tab (see AppRoutes for the full ones).
List<RouteBase> _childRoutesFor(AppTab tab) => switch (tab) {
  AppTab.studios => [
    GoRoute(
      path: ':studioId',
      builder: (_, state) => StudioDetailScreen(studioId: _studioId(state)),
      routes: [
        GoRoute(
          path: 'book',
          builder: (_, state) => BookingCheckoutScreen(studioId: _studioId(state)),
        ),
      ],
    ),
  ],
  // The calendar opens the same details inside its own tab.
  // Check-in and check-out are pushed on the details (customers only; the backend refuses others).
  AppTab.bookings || AppTab.calendar => [
    GoRoute(
      path: ':bookingId',
      builder: (_, state) => BookingDetailScreen(bookingId: _bookingId(state)),
      routes: [
        GoRoute(
          path: 'check-in',
          builder: (_, state) => ConditionReportScreen(bookingId: _bookingId(state)),
        ),
        GoRoute(
          path: 'check-out',
          builder: (_, state) => ConditionReportScreen(bookingId: _bookingId(state), checkOut: true),
        ),
      ],
    ),
  ],
  AppTab.adminBookings || AppTab.adminCalendar => [
    GoRoute(
      path: ':bookingId',
      builder: (_, state) => BookingDetailScreen(bookingId: _bookingId(state)),
    ),
  ],
  AppTab.settings => [
    GoRoute(path: 'profile', builder: (_, _) => const ProfileScreen()),
    GoRoute(path: 'my-cube', builder: (_, _) => const MyCubeScreen()),
    GoRoute(path: 'password', builder: (_, _) => const ChangePasswordScreen()),
    GoRoute(path: 'payment-methods', builder: (_, _) => const PaymentMethodsScreen()),
    GoRoute(path: 'notifications', builder: (_, _) => const NotificationsScreen()),
    GoRoute(
      path: 'address',
      builder: (_, _) => const ProfileScreen(section: ProfileSection.address),
    ),
  ],
  AppTab.adminStudios => [
    // Before ':studioId', which would otherwise match "new".
    GoRoute(path: 'new', builder: (_, _) => const AdminStudioScreen()),
    GoRoute(
      path: ':studioId',
      builder: (_, state) => AdminStudioScreen(studioId: _studioId(state)),
    ),
  ],
  AppTab.adminUsers => [
    GoRoute(
      path: ':userId',
      builder: (_, state) => AdminUserScreen(userId: _userId(state)),
      routes: [
        GoRoute(
          path: 'payments',
          builder: (_, state) => AdminUserPaymentsScreen(userId: _userId(state)),
        ),
      ],
    ),
  ],
  AppTab.adminSettings => [
    GoRoute(path: 'profile', builder: (_, _) => const ProfileScreen()),
    GoRoute(path: 'password', builder: (_, _) => const ChangePasswordScreen()),
    GoRoute(path: 'payment-methods', builder: (_, _) => const PaymentMethodsScreen()),
    GoRoute(path: 'notifications', builder: (_, _) => const NotificationsScreen()),
    GoRoute(
      path: 'address',
      builder: (_, _) => const ProfileScreen(section: ProfileSection.address),
    ),
    GoRoute(path: 'locks', builder: (_, _) => const AdminLocksScreen()),
    GoRoute(path: 'audit', builder: (_, _) => const AdminAuditScreen()),
    GoRoute(
      path: 'vouchers',
      builder: (_, _) => const AdminVouchersScreen(),
      routes: [GoRoute(path: 'new', builder: (_, _) => const AdminVoucherFormScreen())],
    ),
    GoRoute(
      path: 'incidents',
      builder: (_, _) => const AdminIncidentsScreen(),
      routes: [
        GoRoute(
          path: ':incidentId',
          builder: (_, state) => AdminIncidentDetailScreen(incidentId: int.parse(state.pathParameters['incidentId']!)),
        ),
      ],
    ),
  ],
  _ => const [],
};

int _studioId(GoRouterState state) => int.parse(state.pathParameters['studioId']!);

int _userId(GoRouterState state) => int.parse(state.pathParameters['userId']!);

int _bookingId(GoRouterState state) => int.parse(state.pathParameters['bookingId']!);
