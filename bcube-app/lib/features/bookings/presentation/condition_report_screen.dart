import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_messenger.dart';
import '../../../app/theme.dart';
import '../../../core/bookings/booking_repository.dart';
import '../../../core/media/photo_picker.dart';
import '../../../core/rules/rules.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/forms/form_widgets.dart';
import '../../../shared/forms/submit_state.dart';
import '../../../shared/widgets/bcube_card.dart';
import '../../../shared/widgets/buttons.dart';
import '../../../shared/widgets/headers.dart';
import '../../../shared/widgets/screens.dart';
import '../application/booking_providers.dart';
import '../application/offline_access.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/time/clock.dart';

/// Check-in ([checkOut] false) or check-out of a booking: "Alles in Ordnung" or "Problem melden"
/// with a description and photos. booking-service turns a problem into an incident for the
/// admins; after the check-in the details show the door code.
class ConditionReportScreen extends ConsumerWidget {
  const ConditionReportScreen({super.key, required this.bookingId, this.checkOut = false});

  final int bookingId;
  final bool checkOut;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return DetailPage(
      title: checkOut ? l10n.visitCheckOutTitle : l10n.visitCheckInTitle,
      child: ConditionReportBody(bookingId: bookingId, checkOut: checkOut, onDone: () => context.pop()),
    );
  }
}

/// The report itself, without a way out of its own: also used by the visit gate.
class ConditionReportBody extends ConsumerWidget {
  const ConditionReportBody({super.key, required this.bookingId, required this.checkOut, required this.onDone});

  final int bookingId;
  final bool checkOut;

  /// Called after the report was sent (or kept for later).
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Without signal the rules may not load: three photos, as booking-service allows by default.
    return switch (ref.watch(bookingPolicyProvider)) {
      AsyncData(:final value) => _ReportForm(
        bookingId: bookingId,
        checkOut: checkOut,
        maxPhotos: value.incidentMaxImages,
        onDone: onDone,
      ),
      AsyncError() => _ReportForm(bookingId: bookingId, checkOut: checkOut, maxPhotos: 3, onDone: onDone),
      _ => const Center(child: CircularProgressIndicator()),
    };
  }
}

class _ReportForm extends ConsumerStatefulWidget {
  const _ReportForm({required this.bookingId, required this.checkOut, required this.maxPhotos, required this.onDone});

  final int bookingId;
  final bool checkOut;
  final int maxPhotos;
  final VoidCallback onDone;

  @override
  ConsumerState<_ReportForm> createState() => _ReportFormState();
}

class _ReportFormState extends ConsumerState<_ReportForm> with SubmitState {
  final _formKey = GlobalKey<FormState>();
  final _description = TextEditingController();
  final List<Uint8List> _photos = [];

  /// null until chosen; true = problem.
  bool? _problem;
  bool _showChoiceError = false;

  @override
  void dispose() {
    _description.dispose();
    super.dispose();
  }

  Future<void> _addPhoto() async {
    final l10n = AppLocalizations.of(context);
    final source = await showModalBottomSheet<PhotoSource>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_rounded),
              title: Text(l10n.visitTakePhoto),
              onTap: () => Navigator.of(context).pop(PhotoSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_rounded),
              title: Text(l10n.visitChoosePhoto),
              onTap: () => Navigator.of(context).pop(PhotoSource.library),
            ),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;
    try {
      final picked = await ref.read(photoPickerProvider).pick(source, limit: widget.maxPhotos - _photos.length);
      if (mounted) setState(() => _photos.addAll(picked.take(widget.maxPhotos - _photos.length)));
    } on Exception catch (error) {
      // E.g. camera permission denied: say so instead of failing silently.
      if (mounted) setState(() => submitError = error);
    }
  }

  Future<void> _submit() async {
    final problem = _problem;
    if (problem == null) {
      setState(() => _showChoiceError = true);
      return;
    }
    if (problem && !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final report = problem
        ? ConditionReport.problem(description: _description.text, images: List.of(_photos))
        : const ConditionReport.fine();
    final repository = ref.read(bookingRepositoryProvider);
    final l10n = AppLocalizations.of(context);
    String? message;
    final ok = await runSubmit(() async {
      try {
        final result = widget.checkOut
            ? await repository.checkOut(widget.bookingId, report)
            : await repository.checkIn(widget.bookingId, report);
        message = result.message;
        if (!widget.checkOut) await ref.read(offlineAccessProvider.notifier).keep(result.booking);
      } on ApiException catch (error) {
        if (error.kind != ApiErrorKind.network) rethrow;
        // No signal at the door: kept with its time and sent later; the code is on the phone.
        await ref
            .read(offlineAccessProvider.notifier)
            .record(widget.bookingId, checkOut: widget.checkOut, report: report, at: ref.read(clockProvider)());
        message = widget.checkOut ? l10n.offlineCheckOutSaved : l10n.offlineCheckInSaved;
      }
    });
    if (!ok || !mounted) return;
    showAppMessage(ref, message!);
    refreshBookings(ref);
    widget.onDone();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final problem = _problem;
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(BcubeSpacing.md, BcubeSpacing.xs, BcubeSpacing.md, BcubeSpacing.xl),
        children: [
          Text(l10n.visitReportQuestion, style: BcubeTextStyles.title),
          const SizedBox(height: BcubeSpacing.md),
          _Choice(
            icon: Icons.check_circle_rounded,
            title: l10n.visitFine,
            subtitle: l10n.visitFineHint,
            selected: problem == false,
            onTap: () => setState(() {
              _problem = false;
              _showChoiceError = false;
            }),
          ),
          const SizedBox(height: BcubeSpacing.sm),
          _Choice(
            icon: Icons.report_problem_rounded,
            title: l10n.visitProblem,
            subtitle: l10n.visitProblemHint,
            selected: problem == true,
            onTap: () => setState(() {
              _problem = true;
              _showChoiceError = false;
            }),
          ),
          if (_showChoiceError) ...[
            const SizedBox(height: BcubeSpacing.xs),
            Text(l10n.visitChooseCondition, style: BcubeTextStyles.error),
          ],
          if (problem == true) ...[
            const SizedBox(height: BcubeSpacing.lg),
            BcubeTextField(
              controller: _description,
              label: l10n.visitDescription,
              maxLines: 5,
              textInputAction: TextInputAction.newline,
              keyboardType: TextInputType.multiline,
              textCapitalization: TextCapitalization.sentences,
              validator: (value) => (value ?? '').trim().isEmpty ? l10n.visitDescriptionRequired : null,
            ),
            const SizedBox(height: 4),
            Text(l10n.visitDescriptionHint, style: BcubeTextStyles.caption),
            const SizedBox(height: BcubeSpacing.lg),
            SectionEyebrow(title: l10n.visitPhotos(_photos.length, widget.maxPhotos)),
            const SizedBox(height: 4),
            Text(l10n.visitPhotosHint, style: BcubeTextStyles.caption),
            const SizedBox(height: BcubeSpacing.sm),
            Wrap(
              spacing: BcubeSpacing.sm,
              runSpacing: BcubeSpacing.sm,
              children: [
                for (var i = 0; i < _photos.length; i++)
                  _Photo(bytes: _photos[i], index: i, onRemove: () => setState(() => _photos.removeAt(i))),
                if (_photos.length < widget.maxPhotos)
                  SizedBox(
                    width: 96,
                    height: 96,
                    child: OutlinedButton(
                      onPressed: submitting ? null : _addPhoto,
                      style: OutlinedButton.styleFrom(padding: EdgeInsets.zero),
                      child: Semantics(
                        label: l10n.visitAddPhoto,
                        excludeSemantics: true,
                        child: const Icon(Icons.add_a_photo_rounded, color: BcubeColors.accent),
                      ),
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: BcubeSpacing.lg),
          FormErrorText(submitError),
          const SizedBox(height: BcubeSpacing.sm),
          BcubePrimaryButton(
            label: widget.checkOut ? l10n.visitCheckOut : l10n.visitCheckIn,
            loading: submitting,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}

/// One of the two big answers; a radio button for screen readers.
class _Choice extends StatelessWidget {
  const _Choice({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      button: true,
      label: '$title. $subtitle',
      excludeSemantics: true,
      child: BcubeCard(
        padding: EdgeInsets.zero,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(BcubeSpacing.md),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: selected ? BcubeColors.accent : Colors.transparent, width: 2),
            ),
            child: Row(
              children: [
                Icon(icon, color: selected ? BcubeColors.accent : BcubeColors.textSecondary, size: 32),
                const SizedBox(width: BcubeSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: BcubeTextStyles.headline),
                      const SizedBox(height: 2),
                      Text(subtitle, style: BcubeTextStyles.caption),
                    ],
                  ),
                ),
                Icon(
                  selected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                  color: selected ? BcubeColors.accent : BcubeColors.textSecondary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Photo extends StatelessWidget {
  const _Photo({required this.bytes, required this.index, required this.onRemove});

  final Uint8List bytes;
  final int index;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SizedBox(
      width: 96,
      height: 96,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.memory(bytes, fit: BoxFit.cover),
          ),
          Positioned(
            top: -4,
            right: -4,
            child: IconButton(
              tooltip: l10n.visitRemovePhoto(index + 1),
              icon: const CircleAvatar(
                radius: 14,
                backgroundColor: Colors.black87,
                child: Icon(Icons.close_rounded, size: 16, color: Colors.white),
              ),
              onPressed: onRemove,
            ),
          ),
        ],
      ),
    );
  }
}
