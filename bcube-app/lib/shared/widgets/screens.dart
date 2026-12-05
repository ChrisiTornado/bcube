import 'package:material_ui/material_ui.dart';

import 'bcube_background.dart';
import 'headers.dart';

/// A full screen outside the tab shells (login, splash, later register/reset): background +
/// transparent Scaffold. Screens inside a shell get the background from AppShell instead.
class BcubeScaffold extends StatelessWidget {
  const BcubeScaffold({super.key, required this.body});

  final Widget body;

  @override
  Widget build(BuildContext context) => BcubeBackground(child: Scaffold(body: body));
}

/// Root screen of a tab: header with title and logo, then [child] filling the rest.
/// Every tab screen uses this so headers and safe areas stay identical.
class TabPage extends StatelessWidget {
  const TabPage({super.key, required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          RootTabHeader(title: title),
          Expanded(child: child),
        ],
      ),
    );
  }
}

/// A screen pushed inside a tab (details, forms): back button header, then [child].
class DetailPage extends StatelessWidget {
  const DetailPage({super.key, required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          DetailScreenHeader(title: title),
          Expanded(child: child),
        ],
      ),
    );
  }
}
