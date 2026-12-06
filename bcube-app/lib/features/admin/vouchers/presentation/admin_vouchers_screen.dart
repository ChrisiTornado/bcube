import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/app_messenger.dart';
import '../../../../app/routes.dart';
import '../../../../app/theme.dart';
import '../../../../core/admin/admin_voucher_repository.dart';
import '../../../../core/models/payment.dart';
import '../../../../core/network/api_error_text.dart';
import '../../../../core/time/clock.dart';
import '../../../../core/time/vienna_time.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/async_value_view.dart';
import '../../../../shared/widgets/bcube_card.dart';
import '../../../../shared/widgets/buttons.dart';
import '../../../../shared/widgets/dialogs.dart';
import '../../../../shared/widgets/headers.dart';
import '../../../../shared/widgets/screens.dart';
import '../../../../shared/widgets/states.dart';
import '../../../payments/presentation/voucher_text.dart';
import '../application/admin_voucher_providers.dart';

/// Admin: every voucher with its discount, limits and state; create new ones, deactivate old
/// ones. The web has no voucher screen; this follows the payment-service admin API.
class AdminVouchersScreen extends ConsumerWidget {
  const AdminVouchersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final value = ref.watch(adminVouchersPageProvider);
    final pageIndex = ref.watch(adminVouchersPageIndexProvider);
    return DetailPage(
      title: l10n.settingsVouchers,
      child: AsyncValueView(
        value: value,
        loadingMessage: l10n.adminVouchersLoading,
        onRetry: () => ref.invalidate(adminVouchersPageProvider),
        data: (page) => RefreshIndicator(
          onRefresh: () => ref.refresh(adminVouchersPageProvider.future),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(BcubeSpacing.md, BcubeSpacing.xs, BcubeSpacing.md, BcubeSpacing.xl),
            children: [
              BcubePrimaryButton(
                label: l10n.adminVoucherNew,
                icon: Icons.add_rounded,
                onPressed: () => context.go(AppRoutes.adminVoucherNew),
              ),
              const SizedBox(height: BcubeSpacing.md),
              if (page.content.isEmpty)
                Text(l10n.adminVouchersEmpty, style: BcubeTextStyles.bodySecondary, textAlign: TextAlign.center)
              else
                for (final voucher in page.content) ...[
                  AdminVoucherCard(voucher: voucher),
                  const SizedBox(height: BcubeSpacing.sm),
                ],
              PaginationFooter(
                currentPage: pageIndex,
                totalPages: page.totalPages,
                loading: value.isLoading,
                onPrevious: () => ref.read(adminVouchersPageIndexProvider.notifier).goTo(pageIndex - 1),
                onNext: () => ref.read(adminVouchersPageIndexProvider.notifier).goTo(pageIndex + 1),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AdminVoucherCard extends ConsumerStatefulWidget {
  const AdminVoucherCard({super.key, required this.voucher});

  final Voucher voucher;

  @override
  ConsumerState<AdminVoucherCard> createState() => _AdminVoucherCardState();
}

class _AdminVoucherCardState extends ConsumerState<AdminVoucherCard> {
  bool _busy = false;

  Future<void> _deactivate() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showConfirmDialog(
      context,
      title: l10n.adminVoucherDeactivateTitle,
      message: l10n.adminVoucherDeactivateMessage(widget.voucher.code),
      confirmLabel: l10n.adminVoucherDeactivate,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    setState(() => _busy = true);
    try {
      await ref.read(adminVoucherRepositoryProvider).deactivate(widget.voucher.id);
      showAppMessage(ref, l10n.adminVoucherDeactivated);
      ref.invalidate(adminVouchersPageProvider);
    } on Exception catch (error) {
      showAppMessage(ref, error.describe(l10n));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final voucher = widget.voucher;
    final expired = voucher.isExpired(ref.watch(clockProvider)());
    final (stateLabel, stateColor, stateIcon) = !voucher.active
        ? (l10n.adminVoucherInactive, BcubeColors.textSecondary, Icons.block_rounded)
        : expired
        ? (l10n.adminVoucherExpired, BcubeColors.textSecondary, Icons.event_busy_rounded)
        : (l10n.adminVoucherActive, BcubeColors.success, Icons.check_circle_rounded);
    final total = voucher.maxRedemptionsTotal;
    return BcubeCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(voucher.code, style: BcubeTextStyles.headline)),
              BcubeTag(label: stateLabel, icon: stateIcon, color: stateColor),
            ],
          ),
          Text(voucher.name, style: BcubeTextStyles.bodySecondary),
          const SizedBox(height: BcubeSpacing.xs),
          Text(voucher.discountLabel(l10n), style: BcubeTextStyles.body.copyWith(color: BcubeColors.accent)),
          Text(
            l10n.adminVoucherLimits(
              voucher.maxRedemptionsPerUser ?? 1,
              total == null ? '' : l10n.adminVoucherTotalLimit(total),
            ),
            style: BcubeTextStyles.caption,
          ),
          if (voucher.expiresAt != null)
            Text(
              l10n.adminVoucherExpires(ViennaTime.formatBookingDate(voucher.expiresAt!)),
              style: BcubeTextStyles.caption,
            ),
          if (voucher.requiresCardVerification) ...[
            const SizedBox(height: BcubeSpacing.xs),
            BcubeTag(label: l10n.adminVoucherCardCheck, icon: Icons.credit_card_rounded),
          ],
          if (voucher.active && !expired) ...[
            const SizedBox(height: BcubeSpacing.sm),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: _busy ? null : _deactivate,
                icon: const Icon(Icons.block_rounded, size: 18),
                label: Text(l10n.adminVoucherDeactivate),
                style: TextButton.styleFrom(foregroundColor: BcubeColors.danger),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
