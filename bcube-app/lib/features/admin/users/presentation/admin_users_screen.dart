import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/routes.dart';
import '../../../../app/theme.dart';
import '../../../../core/models/user.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/async_value_view.dart';
import '../../../../shared/widgets/bcube_card.dart';
import '../../../../shared/widgets/headers.dart';
import '../../../../shared/widgets/screens.dart';
import '../../../../shared/widgets/states.dart';
import '../../../../shared/widgets/user_avatar.dart';
import '../application/admin_user_providers.dart';

/// Admin "Nutzer" tab: every account, a page at a time (web: users view).
class AdminUsersScreen extends ConsumerWidget {
  const AdminUsersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final value = ref.watch(adminUsersPageProvider);
    final pageIndex = ref.watch(adminUsersPageIndexProvider);
    return TabPage(
      title: l10n.tabUsers,
      child: AsyncValueView(
        value: value,
        loadingMessage: l10n.adminUsersLoading,
        onRetry: () => ref.invalidate(adminUsersPageProvider),
        data: (page) => RefreshIndicator(
          onRefresh: () => ref.refresh(adminUsersPageProvider.future),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(BcubeSpacing.md, BcubeSpacing.xs, BcubeSpacing.md, BcubeSpacing.xl),
            children: [
              if (page.content.isEmpty)
                Text(l10n.adminUsersEmpty, style: BcubeTextStyles.bodySecondary, textAlign: TextAlign.center)
              else
                for (final user in page.content) ...[
                  AdminUserCard(user: user, onTap: () => context.go(AppRoutes.adminUserDetail(user.id))),
                  const SizedBox(height: BcubeSpacing.sm),
                ],
              PaginationFooter(
                currentPage: pageIndex,
                totalPages: page.totalPages,
                loading: value.isLoading,
                onPrevious: () => ref.read(adminUsersPageIndexProvider.notifier).goTo(pageIndex - 1),
                onNext: () => ref.read(adminUsersPageIndexProvider.notifier).goTo(pageIndex + 1),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AdminUserCard extends StatelessWidget {
  const AdminUserCard({super.key, required this.user, required this.onTap});

  final User user;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BcubeCard(
      padding: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(BcubeSpacing.md),
          child: Row(
            children: [
              UserAvatar(user: user),
              const SizedBox(width: BcubeSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(user.displayName, style: BcubeTextStyles.headline),
                    Text(user.email, style: BcubeTextStyles.bodySecondary, overflow: TextOverflow.ellipsis),
                    if ((user.phone ?? '').isNotEmpty) Text(user.phone!, style: BcubeTextStyles.caption),
                    const SizedBox(height: BcubeSpacing.xs),
                    Wrap(
                      spacing: BcubeSpacing.xs,
                      runSpacing: BcubeSpacing.xs,
                      children: [
                        BcubeTag(
                          label: user.isAdmin ? l10n.roleAdmin : l10n.roleUser,
                          icon: user.isAdmin ? Icons.admin_panel_settings_rounded : Icons.person_rounded,
                          color: user.isAdmin ? BcubeColors.accent : BcubeColors.textPrimary,
                        ),
                        if (user.isGoogleAccount)
                          BcubeTag(label: l10n.adminUserGoogle, icon: Icons.g_mobiledata_rounded),
                        if (user.isAppleAccount) BcubeTag(label: l10n.adminUserApple, icon: Icons.apple_rounded),
                      ],
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: BcubeColors.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}
