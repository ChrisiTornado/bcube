import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/session/session_controller.dart';
import '../features/auth/presentation/login_screen.dart';
import '../features/placeholder/placeholder_tab_screen.dart';
import '../features/settings/settings_screen.dart';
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
    redirect: (context, state) =>
        resolveRedirect(session: ref.read(sessionControllerProvider), location: state.matchedLocation),
    routes: [
      GoRoute(path: AppRoutes.splash, builder: (_, _) => const SplashScreen()),
      GoRoute(path: AppRoutes.login, builder: (_, _) => const LoginScreen()),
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

/// One tab bar with a separate navigation stack per tab (like SwiftUI TabView + NavigationStack).
StatefulShellRoute _shell(List<AppTab> tabs) {
  return StatefulShellRoute.indexedStack(
    builder: (context, state, navigationShell) => AppShell(navigationShell: navigationShell, tabs: tabs),
    branches: [
      for (final tab in tabs)
        StatefulShellBranch(
          routes: [GoRoute(path: tab.path, builder: (_, _) => _screenFor(tab))],
        ),
    ],
  );
}

Widget _screenFor(AppTab tab) => switch (tab) {
  AppTab.settings || AppTab.adminSettings => const SettingsScreen(),
  _ => PlaceholderTabScreen(tab: tab),
};
