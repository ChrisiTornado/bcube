import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme.dart';
import '../../../../shared/widgets/bcube_card.dart';
import '../../../../shared/widgets/brand.dart';
import '../../../../shared/widgets/screens.dart';

/// Frame of every auth screen (login, register, reset steps, complete profile): brand badge,
/// a card with title, subtitle and [child], and an optional [footer] below the card.
/// Shows a back button when there is a screen to go back to.
class AuthFormLayout extends StatelessWidget {
  const AuthFormLayout({super.key, required this.title, this.subtitle, required this.child, this.footer});

  final String title;
  final String? subtitle;
  final Widget child;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final canPop = GoRouter.of(context).canPop();
    return BcubeScaffold(
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(BcubeSpacing.lg),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Center(child: BrandBadge()),
                      const SizedBox(height: BcubeSpacing.xl),
                      BcubeCard(
                        padding: const EdgeInsets.all(BcubeSpacing.lg),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Semantics(header: true, child: Text(title, style: BcubeTextStyles.display)),
                            if (subtitle != null) ...[
                              const SizedBox(height: 6),
                              Text(subtitle!, style: BcubeTextStyles.bodySecondary),
                            ],
                            const SizedBox(height: BcubeSpacing.lg),
                            child,
                          ],
                        ),
                      ),
                      if (footer != null) ...[const SizedBox(height: BcubeSpacing.md), footer!],
                    ],
                  ),
                ),
              ),
            ),
            if (canPop)
              Positioned(
                top: 4,
                left: 8,
                child: IconButton(
                  tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                  icon: const Icon(Icons.chevron_left_rounded, size: 30),
                  onPressed: () => context.pop(),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// "Noch kein Konto? Registrieren" style line: text plus a link button.
class AuthFooterLink extends StatelessWidget {
  const AuthFooterLink({super.key, required this.text, required this.linkLabel, required this.onPressed});

  final String text;
  final String linkLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(text, style: BcubeTextStyles.bodySecondary),
        TextButton(onPressed: onPressed, child: Text(linkLabel)),
      ],
    );
  }
}
