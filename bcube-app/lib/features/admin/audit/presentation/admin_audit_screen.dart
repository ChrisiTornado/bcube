import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme.dart';
import '../../../../core/admin/admin_ops_repository.dart';
import '../../../../core/time/vienna_time.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/async_value_view.dart';
import '../../../../shared/widgets/bcube_card.dart';
import '../../../../shared/widgets/screens.dart';
import '../../../../shared/widgets/states.dart';

/// Admin "Protokoll": what admins changed (cubes, users, refunds, vouchers, incidents, cancellations).
class AdminAuditScreen extends ConsumerWidget {
  const AdminAuditScreen({super.key});

  static IconData _icon(String targetType) => switch (targetType) {
    'STUDIO' => Icons.meeting_room_rounded,
    'USER' => Icons.person_rounded,
    'BOOKING' => Icons.event_rounded,
    'VOUCHER' => Icons.local_offer_rounded,
    'INCIDENT' => Icons.report_rounded,
    _ => Icons.history_rounded,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final value = ref.watch(adminAuditPageProvider);
    final pageIndex = ref.watch(adminAuditPageIndexProvider);
    return DetailPage(
      title: l10n.settingsAudit,
      child: AsyncValueView(
        value: value,
        loadingMessage: l10n.auditLoading,
        onRetry: () => ref.invalidate(adminAuditPageProvider),
        data: (page) => RefreshIndicator(
          onRefresh: () => ref.refresh(adminAuditPageProvider.future),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(BcubeSpacing.md, BcubeSpacing.xs, BcubeSpacing.md, BcubeSpacing.xl),
            children: [
              if (page.content.isEmpty)
                Text(l10n.auditEmpty, style: BcubeTextStyles.bodySecondary, textAlign: TextAlign.center)
              else
                for (final entry in page.content) ...[
                  BcubeCard(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(_icon(entry.targetType), color: BcubeColors.accent),
                        const SizedBox(width: BcubeSpacing.sm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(entry.summary, style: BcubeTextStyles.body),
                              const SizedBox(height: 2),
                              Text(
                                '${ViennaTime.formatBookingDate(entry.createdAt)}, '
                                '${ViennaTime.formatTime(entry.createdAt)} · '
                                '${entry.actorName ?? (entry.actorId != null ? l10n.auditDeletedActor(entry.actorId!) : l10n.auditSystem)}',
                                style: BcubeTextStyles.caption,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: BcubeSpacing.sm),
                ],
              PaginationFooter(
                currentPage: pageIndex,
                totalPages: page.totalPages,
                loading: value.isLoading,
                onPrevious: () => ref.read(adminAuditPageIndexProvider.notifier).goTo(pageIndex - 1),
                onNext: () => ref.read(adminAuditPageIndexProvider.notifier).goTo(pageIndex + 1),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
