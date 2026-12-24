import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_tab.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/bcube_background.dart';
import '../bookings/presentation/visit_gate.dart';

class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.navigationShell, required this.tabs});

  final StatefulNavigationShell navigationShell;
  final List<AppTab> tabs;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final shell = BcubeBackground(
      child: Scaffold(
        body: navigationShell,
        bottomNavigationBar: NavigationBar(
          selectedIndex: navigationShell.currentIndex,
          // Tapping the active tab again pops it back to its root, as on iOS.
          onDestinationSelected: (index) =>
              navigationShell.goBranch(index, initialLocation: index == navigationShell.currentIndex),
          destinations: [for (final tab in tabs) NavigationDestination(icon: Icon(tab.icon), label: tab.label(l10n))],
        ),
      ),
    );
    return VisitGate(child: shell);
  }
}
