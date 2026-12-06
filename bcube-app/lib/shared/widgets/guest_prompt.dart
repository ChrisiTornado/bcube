import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../app/theme.dart';
import '../../core/session/session_controller.dart';
import '../../l10n/app_localizations.dart';
import 'states.dart';

/// Whether nobody is signed in (guests browse cubes and the map, like on the web).
final isGuestProvider = Provider<bool>(
  (ref) => ref.watch(sessionControllerProvider.select((session) => session.value?.user == null)),
);

/// For guests on a tab that needs an account (web: "Melde dich an, um deine Buchungen zu sehen"):
/// what they would find here, and a sign-in that comes back to [returnTo].
class GuestPrompt extends StatelessWidget {
  const GuestPrompt({super.key, required this.title, required this.message, required this.returnTo});

  final String title;
  final String message;
  final String returnTo;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListView(
      padding: const EdgeInsets.all(BcubeSpacing.md),
      children: [
        EmptyStateCard(
          title: title,
          message: message,
          actionLabel: l10n.loginButton,
          onAction: () => context.go(AppRoutes.loginFrom(returnTo)),
        ),
      ],
    );
  }
}
