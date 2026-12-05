import 'package:material_ui/material_ui.dart';

import '../../app/app_tab.dart';
import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/screens.dart';
import '../../shared/widgets/states.dart';

/// Stand-in for tabs whose feature is built in a later phase.
class PlaceholderTabScreen extends StatelessWidget {
  const PlaceholderTabScreen({super.key, required this.tab});

  final AppTab tab;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return TabPage(
      title: tab.label(l10n),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(BcubeSpacing.lg),
          child: EmptyStateCard(title: l10n.comingSoonTitle, message: l10n.comingSoonMessage),
        ),
      ),
    );
  }
}
