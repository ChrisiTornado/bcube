import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/routes.dart';
import '../../../../app/theme.dart';
import '../../../../core/models/incident.dart';
import '../../../../core/time/vienna_time.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/async_value_view.dart';
import '../../../../shared/widgets/bcube_card.dart';
import '../../../../shared/widgets/screens.dart';
import '../../../../shared/widgets/states.dart';
import '../application/admin_incident_providers.dart';
import 'incident_text.dart';

/// Admin: problems customers reported at check-in or check-out, open ones first by default.
class AdminIncidentsScreen extends ConsumerWidget {
  const AdminIncidentsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final value = ref.watch(adminIncidentsPageProvider);
    final pageIndex = ref.watch(adminIncidentsPageIndexProvider);
    final filter = ref.watch(adminIncidentsFilterProvider);
    void select(IncidentStatus? status) {
      ref.read(adminIncidentsFilterProvider.notifier).select(status);
      ref.read(adminIncidentsPageIndexProvider.notifier).goTo(0);
    }

    return DetailPage(
      title: l10n.settingsIncidents,
      child: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: BcubeSpacing.md),
            child: Row(
              spacing: BcubeSpacing.xs,
              children: [
                for (final status in [IncidentStatus.open, IncidentStatus.inProgress, IncidentStatus.resolved, null])
                  ChoiceChip(
                    label: Text(status?.label(l10n) ?? l10n.incidentsFilterAll),
                    selected: filter == status,
                    onSelected: (_) => select(status),
                  ),
              ],
            ),
          ),
          Expanded(
            child: AsyncValueView(
              value: value,
              loadingMessage: l10n.incidentsLoading,
              onRetry: () => ref.invalidate(adminIncidentsPageProvider),
              data: (page) => RefreshIndicator(
                onRefresh: () => ref.refresh(adminIncidentsPageProvider.future),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    BcubeSpacing.md,
                    BcubeSpacing.sm,
                    BcubeSpacing.md,
                    BcubeSpacing.xl,
                  ),
                  children: [
                    if (page.content.isEmpty)
                      Text(l10n.incidentsEmpty, style: BcubeTextStyles.bodySecondary, textAlign: TextAlign.center)
                    else
                      for (final incident in page.content) ...[
                        _IncidentCard(incident: incident),
                        const SizedBox(height: BcubeSpacing.sm),
                      ],
                    PaginationFooter(
                      currentPage: pageIndex,
                      totalPages: page.totalPages,
                      loading: value.isLoading,
                      onPrevious: () => ref.read(adminIncidentsPageIndexProvider.notifier).goTo(pageIndex - 1),
                      onNext: () => ref.read(adminIncidentsPageIndexProvider.notifier).goTo(pageIndex + 1),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _IncidentCard extends StatelessWidget {
  const _IncidentCard({required this.incident});

  final Incident incident;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BcubeCard(
      padding: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => context.go(AppRoutes.adminIncidentDetail(incident.id)),
        child: Padding(
          padding: const EdgeInsets.all(BcubeSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text(incident.studioName, style: BcubeTextStyles.headline)),
                  IncidentStatusTag(status: incident.status),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                '${ViennaTime.formatBookingDate(incident.createdAt)}, ${ViennaTime.formatTime(incident.createdAt)} · '
                '${incident.atCheckOut ? l10n.incidentAtCheckOut : l10n.incidentAtCheckIn}',
                style: BcubeTextStyles.caption,
              ),
              const SizedBox(height: BcubeSpacing.xs),
              Text(incident.description, style: BcubeTextStyles.body, maxLines: 3, overflow: TextOverflow.ellipsis),
              const SizedBox(height: BcubeSpacing.xs),
              Text(
                '${incident.customerName} · ${l10n.incidentPhotoCount(incident.imageCount)}',
                style: BcubeTextStyles.caption,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
