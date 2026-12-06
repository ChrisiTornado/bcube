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
import '../../admin/studios/application/admin_studio_providers.dart';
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
    final pageProvider = admin ? adminStudiosPageProvider : studiosPageProvider;
    final indexProvider = admin ? adminStudiosPageIndexProvider : studiosPageIndexProvider;
    final value = ref.watch(pageProvider);
    final pageIndex = ref.watch(indexProvider);

    return TabPage(
      title: l10n.tabStudios,
      child: AsyncValueView(
        value: value,
        loadingMessage: l10n.studiosLoading,
        onRetry: () => ref.invalidate(pageProvider),
        data: (page) => RefreshIndicator(
          onRefresh: () => ref.refresh(pageProvider.future),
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
                onPrevious: () => ref.read(indexProvider.notifier).goTo(pageIndex - 1),
                onNext: () => ref.read(indexProvider.notifier).goTo(pageIndex + 1),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
