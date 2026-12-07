import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/app_messenger.dart';
import '../../../../app/routes.dart';
import '../../../../app/theme.dart';
import '../../../../core/admin/admin_incident_repository.dart';
import '../../../../core/models/incident.dart';
import '../../../../core/time/vienna_time.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/forms/form_widgets.dart';
import '../../../../shared/forms/submit_state.dart';
import '../../../../shared/widgets/async_value_view.dart';
import '../../../../shared/widgets/bcube_card.dart';
import '../../../../shared/widgets/buttons.dart';
import '../../../../shared/widgets/detail_row.dart';
import '../../../../shared/widgets/headers.dart';
import '../../../../shared/widgets/screens.dart';
import '../application/admin_incident_providers.dart';
import 'incident_text.dart';

/// Admin: one incident with its photos, the customer, the booking and the booking before it in
/// the same cube (who most likely left the problem); status and an internal note can be changed.
class AdminIncidentDetailScreen extends ConsumerWidget {
  const AdminIncidentDetailScreen({super.key, required this.incidentId});

  final int incidentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return DetailPage(
      title: l10n.incidentTitle(incidentId),
      child: AsyncValueView(
        value: ref.watch(adminIncidentProvider(incidentId)),
        onRetry: () => ref.invalidate(adminIncidentProvider(incidentId)),
        data: (incident) => ListView(
          padding: const EdgeInsets.fromLTRB(BcubeSpacing.md, BcubeSpacing.xs, BcubeSpacing.md, BcubeSpacing.xl),
          children: [
            BcubeCard(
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
                    incident.atCheckOut ? l10n.incidentAtCheckOut : l10n.incidentAtCheckIn,
                    style: BcubeTextStyles.caption,
                  ),
                  const SizedBox(height: BcubeSpacing.sm),
                  SelectableText(incident.description, style: BcubeTextStyles.body),
                ],
              ),
            ),
            if (incident.photos.isNotEmpty) ...[
              const SizedBox(height: BcubeSpacing.md),
              SizedBox(
                height: 200,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: incident.photos.length,
                  separatorBuilder: (_, _) => const SizedBox(width: BcubeSpacing.sm),
                  itemBuilder: (context, i) => Semantics(
                    image: true,
                    label: l10n.incidentPhoto(i + 1),
                    child: GestureDetector(
                      onTap: () => _showPhoto(context, incident, i),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.memory(incident.photos[i], fit: BoxFit.cover, width: 200, height: 200),
                      ),
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: BcubeSpacing.md),
            BcubeCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DetailRow(label: l10n.incidentReportedAt, value: _dayAndTime(incident.createdAt)),
                  if (incident.resolvedAt case final resolved?)
                    DetailRow(label: l10n.incidentResolvedAt, value: _dayAndTime(resolved)),
                  DetailRow(label: l10n.incidentCustomer, value: incident.customerName),
                  if (incident.customerEmail case final email?) SelectableText(email, style: BcubeTextStyles.caption),
                  if (incident.customerPhone case final phone?) SelectableText(phone, style: BcubeTextStyles.caption),
                  if (incident.bookingStart case final start?)
                    DetailRow(
                      label: l10n.incidentBooking,
                      value:
                          '#${incident.bookingId}, ${ViennaTime.formatBookingDate(start)}, '
                          '${ViennaTime.formatTime(start)} – ${ViennaTime.formatTime(incident.bookingEnd ?? start)}',
                    ),
                  const SizedBox(height: BcubeSpacing.sm),
                  BcubeSecondaryButton(
                    label: l10n.incidentOpenBooking,
                    icon: Icons.event_note_rounded,
                    onPressed: () => context.go(AppRoutes.adminBookingDetail(incident.bookingId)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: BcubeSpacing.md),
            SectionEyebrow(title: l10n.incidentPrevious),
            const SizedBox(height: BcubeSpacing.xs),
            BcubeCard(child: _Previous(previous: incident.previousBooking)),
            const SizedBox(height: BcubeSpacing.md),
            SectionEyebrow(title: l10n.incidentHandling),
            const SizedBox(height: BcubeSpacing.xs),
            _HandlingForm(incident: incident),
          ],
        ),
      ),
    );
  }

  void _showPhoto(BuildContext context, Incident incident, int index) => showDialog<void>(
    context: context,
    builder: (context) => Dialog(
      insetPadding: const EdgeInsets.all(BcubeSpacing.sm),
      child: InteractiveViewer(child: Image.memory(incident.photos[index], fit: BoxFit.contain)),
    ),
  );
}

String _dayAndTime(DateTime instant) => '${ViennaTime.formatBookingDate(instant)}, ${ViennaTime.formatTime(instant)}';

class _Previous extends StatelessWidget {
  const _Previous({required this.previous});

  final PreviousBooking? previous;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final previous = this.previous;
    if (previous == null) return Text(l10n.incidentPreviousNone, style: BcubeTextStyles.bodySecondary);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.incidentPreviousHint, style: BcubeTextStyles.caption),
        const SizedBox(height: BcubeSpacing.xs),
        DetailRow(label: l10n.incidentCustomer, value: previous.customerName),
        if (previous.customerEmail case final email?) SelectableText(email, style: BcubeTextStyles.caption),
        DetailRow(
          label: l10n.incidentBooking,
          value:
              '#${previous.bookingId}, ${ViennaTime.formatBookingDate(previous.start)}, '
              '${ViennaTime.formatTime(previous.start)} – ${ViennaTime.formatTime(previous.end)}',
        ),
        Text(
          previous.checkedOutAt == null
              ? l10n.incidentPreviousNotCheckedOut
              : l10n.incidentPreviousCheckedOut(ViennaTime.formatTime(previous.checkedOutAt!)),
          style: BcubeTextStyles.caption,
        ),
        const SizedBox(height: BcubeSpacing.sm),
        BcubeSecondaryButton(
          label: l10n.incidentOpenBooking,
          icon: Icons.event_note_rounded,
          onPressed: () => context.go(AppRoutes.adminBookingDetail(previous.bookingId)),
        ),
      ],
    );
  }
}

class _HandlingForm extends ConsumerStatefulWidget {
  const _HandlingForm({required this.incident});

  final Incident incident;

  @override
  ConsumerState<_HandlingForm> createState() => _HandlingFormState();
}

class _HandlingFormState extends ConsumerState<_HandlingForm> with SubmitState {
  late IncidentStatus _status = widget.incident.status;
  late final _note = TextEditingController(text: widget.incident.adminNote ?? '');

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final id = widget.incident.id;
    final note = _note.text.trim();
    final ok = await runSubmit(
      () => ref
          .read(adminIncidentRepositoryProvider)
          .updateIncident(id, status: _status, adminNote: note.isEmpty ? null : note),
    );
    if (!ok || !mounted) return;
    showAppMessage(ref, l10n.incidentSaved);
    ref
      ..invalidate(adminIncidentProvider(id))
      ..invalidate(adminIncidentsPageProvider)
      ..invalidate(adminUnresolvedIncidentsProvider);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BcubeCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.incidentStatus, style: BcubeTextStyles.caption),
          const SizedBox(height: BcubeSpacing.xs),
          Wrap(
            spacing: BcubeSpacing.xs,
            runSpacing: BcubeSpacing.xs,
            children: [
              for (final status in IncidentStatus.values)
                ChoiceChip(
                  label: Text(status.label(l10n)),
                  selected: _status == status,
                  onSelected: submitting ? null : (_) => setState(() => _status = status),
                ),
            ],
          ),
          const SizedBox(height: BcubeSpacing.md),
          BcubeTextField(
            controller: _note,
            label: l10n.incidentNote,
            maxLines: 4,
            keyboardType: TextInputType.multiline,
            textInputAction: TextInputAction.newline,
            textCapitalization: TextCapitalization.sentences,
          ),
          const SizedBox(height: BcubeSpacing.sm),
          FormErrorText(submitError),
          const SizedBox(height: BcubeSpacing.sm),
          BcubePrimaryButton(label: l10n.incidentSave, loading: submitting, onPressed: _save),
        ],
      ),
    );
  }
}
