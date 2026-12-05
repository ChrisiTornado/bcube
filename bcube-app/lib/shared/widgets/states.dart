import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';
import 'bcube_card.dart';
import 'buttons.dart';

/// Centred card with a spinner and a message (iOS `BcubeLoadingScreen`).
class BcubeLoadingView extends StatelessWidget {
  const BcubeLoadingView({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: BcubeCard(
          child: SizedBox(
            width: double.infinity,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 8),
                const CircularProgressIndicator(),
                const SizedBox(height: 16),
                Text(message, textAlign: TextAlign.center, style: BcubeTextStyles.caption),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Title, message and an optional action (iOS `EmptyStateCard`). Also used for errors.
class EmptyStateCard extends StatelessWidget {
  const EmptyStateCard({super.key, required this.title, required this.message, this.actionLabel, this.onAction});

  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return BcubeCard(
      child: SizedBox(
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title, style: BcubeTextStyles.title),
            const SizedBox(height: 12),
            Text(message, style: BcubeTextStyles.bodySecondary),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 18),
              BcubePrimaryButton(label: actionLabel!, onPressed: onAction),
            ],
          ],
        ),
      ),
    );
  }
}

/// Previous / "Seite x von y" / next (iOS `PaginationFooter`). [currentPage] is 0-based.
/// Hidden when there is only one page.
class PaginationFooter extends StatelessWidget {
  const PaginationFooter({
    super.key,
    required this.currentPage,
    required this.totalPages,
    required this.onPrevious,
    required this.onNext,
    this.loading = false,
  });

  final int currentPage;
  final int totalPages;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    if (totalPages <= 1) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final canGoBack = currentPage > 0;
    final canGoForward = currentPage < totalPages - 1;

    return BcubeCard(
      child: Row(
        children: [
          Expanded(
            child: BcubeSecondaryButton(
              label: l10n.paginationPrevious,
              icon: Icons.chevron_left_rounded,
              loading: loading,
              onPressed: canGoBack ? onPrevious : null,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(l10n.paginationPage(currentPage + 1, totalPages), style: BcubeTextStyles.caption),
                if (loading)
                  Text(l10n.paginationLoading, style: BcubeTextStyles.caption.copyWith(color: BcubeColors.accent)),
              ],
            ),
          ),
          Expanded(
            child: BcubeSecondaryButton(
              label: l10n.paginationNext,
              icon: Icons.chevron_right_rounded,
              loading: loading,
              onPressed: canGoForward ? onNext : null,
            ),
          ),
        ],
      ),
    );
  }
}
