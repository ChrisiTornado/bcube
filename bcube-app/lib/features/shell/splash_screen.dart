import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../shared/widgets/screens.dart';
import '../../shared/widgets/states.dart';

/// Shown while the stored session is restored.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BcubeScaffold(body: BcubeLoadingView(message: AppLocalizations.of(context).loadingSession));
  }
}
