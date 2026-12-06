import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../app/theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/async_value_view.dart';
import '../../../shared/widgets/buttons.dart';
import '../../../shared/widgets/screens.dart';
import '../../../shared/widgets/states.dart';
import '../application/studio_providers.dart';
import 'widgets/studio_card.dart';

/// "Cubes" tab: the bookable studios, a page at a time.
class StudiosScreen extends ConsumerWidget {
  const StudiosScreen({super.key, this.admin = false});

  /// Admin "Cubes" tab: a button for a new cube; a card opens the cube's edit screen.
  final bool admin;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final value = ref.watch(studiosPageProvider);
    final pageIndex = ref.watch(studiosPageIndexProvider);

    return TabPage(
      title: l10n.tabStudios,
      child: AsyncValueView(
        value: value,
        loadingMessage: l10n.studiosLoading,
        onRetry: () => ref.invalidate(studiosPageProvider),
        data: (page) => RefreshIndicator(
          onRefresh: () => ref.refresh(studiosPageProvider.future),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(BcubeSpacing.md, BcubeSpacing.xs, BcubeSpacing.md, BcubeSpacing.xl),
            children: [
              if (admin) ...[
                BcubePrimaryButton(
                  label: l10n.adminStudioNew,
                  icon: Icons.add_rounded,
                  onPressed: () => context.go(AppRoutes.adminStudioNew),
                ),
                const SizedBox(height: BcubeSpacing.md),
              ],
              if (page.content.isEmpty)
                EmptyStateCard(title: l10n.studiosEmptyTitle, message: l10n.studiosEmptyMessage)
              else
                for (final studio in page.content) ...[
                  StudioCard(
                    studio: studio,
                    onTap: () =>
                        context.go(admin ? AppRoutes.adminStudioDetail(studio.id) : AppRoutes.studioDetail(studio.id)),
                  ),
                  const SizedBox(height: BcubeSpacing.md),
                ],
              PaginationFooter(
                currentPage: pageIndex,
                totalPages: page.totalPages,
                loading: value.isLoading,
                onPrevious: () => ref.read(studiosPageIndexProvider.notifier).goTo(pageIndex - 1),
                onNext: () => ref.read(studiosPageIndexProvider.notifier).goTo(pageIndex + 1),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
