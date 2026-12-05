import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_messenger.dart';
import '../../../app/routes.dart';
import '../../../app/theme.dart';
import '../../../core/bookings/booking_repository.dart';
import '../../../core/models/booking.dart';
import '../../../core/models/studio.dart';
import '../../../core/session/session_controller.dart';
import '../../../core/time/vienna_time.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/format/formatters.dart';
import '../../../shared/forms/form_widgets.dart';
import '../../../shared/forms/submit_state.dart';
import '../../../shared/widgets/bcube_card.dart';
import '../../../shared/widgets/buttons.dart';
import '../../../shared/widgets/screens.dart';
import '../application/studio_providers.dart';

/// Summary of the chosen cube, day and time with the price, then the booking itself.
class BookingCheckoutScreen extends ConsumerStatefulWidget {
  const BookingCheckoutScreen({super.key, required this.studioId});

  final int studioId;

  @override
  ConsumerState<BookingCheckoutScreen> createState() => _BookingCheckoutScreenState();
}

class _BookingCheckoutScreenState extends ConsumerState<BookingCheckoutScreen> with SubmitState {
  /// A created booking that still waits for payment (handled in the payment step, phase 4).
  BookingDetails? _awaitingPayment;

  int get _id => widget.studioId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final studio = ref.watch(studioProvider(_id)).value;
    final draft = ref.watch(bookingDraftProvider(_id));

    // Opened without a selection (e.g. a deep link): back to the picker.
    if (studio == null || draft == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.go(AppRoutes.studioDetail(_id));
      });
      return const SizedBox.shrink();
    }

    final awaiting = _awaitingPayment;
    return PopScope(
      // Leaving a booking that is not paid frees the slot again, as the web app does.
      canPop: awaiting == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && awaiting != null) _discard(awaiting);
      },
      child: DetailPage(
        title: l10n.checkoutTitle,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(BcubeSpacing.md, BcubeSpacing.xs, BcubeSpacing.md, BcubeSpacing.xl),
          children: [
            _Summary(studio: studio, draft: draft),
            const SizedBox(height: BcubeSpacing.md),
            if (awaiting == null) ...[
              BcubePrimaryButton(label: l10n.checkoutBook, loading: submitting, onPressed: () => _book(studio, draft)),
              FormErrorText(submitError),
            ] else
              BcubeCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(l10n.checkoutPaymentTitle, style: BcubeTextStyles.headline),
                    const SizedBox(height: BcubeSpacing.sm),
                    Text(
                      l10n.checkoutPaymentMessage(formatEuro(awaiting.amountDueCents ?? 0)),
                      style: BcubeTextStyles.bodySecondary,
                    ),
                    const SizedBox(height: BcubeSpacing.md),
                    BcubeSecondaryButton(
                      label: l10n.checkoutDiscard,
                      loading: submitting,
                      foreground: BcubeColors.danger,
                      onPressed: () => _discard(awaiting),
                    ),
                    FormErrorText(submitError),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _book(Studio studio, BookingDraft draft) async {
    final user = ref.read(sessionControllerProvider).value?.user;
    if (user == null) return;
    ({BookingDetails booking, String message})? result;
    final ok = await runSubmit(() async {
      result = await ref
          .read(bookingRepositoryProvider)
          .createBooking(user: user, studio: studio, date: draft.day, startMinutes: draft.start, endMinutes: draft.end);
    });
    // Whatever happened, the occupied times may have changed (also on an overlap error).
    ref.invalidate(bookingAvailabilityProvider(_id));
    final created = result;
    if (!ok || created == null || !mounted) return;
    if (created.booking.needsPayment) {
      setState(() => _awaitingPayment = created.booking);
      return;
    }
    _finish(created.message);
  }

  Future<void> _discard(BookingDetails booking) async {
    final ok = await runSubmit(() => ref.read(bookingRepositoryProvider).cancelBooking(booking.id));
    ref.invalidate(bookingAvailabilityProvider(_id));
    if (!ok || !mounted) return;
    setState(() => _awaitingPayment = null);
    showAppMessage(ref, AppLocalizations.of(context).checkoutDiscarded);
  }

  void _finish(String message) {
    ref.read(bookingDraftProvider(_id).notifier).clear();
    showAppMessage(ref, message);
    // The bookings tab lists it; booking details follow in phase 5.
    context.go(AppRoutes.bookings);
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.studio, required this.draft});

  final Studio studio;
  final BookingDraft draft;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final rate = studio.hourlyRateCents;
    return BcubeCard(
      child: Column(
        children: [
          _Row(label: l10n.checkoutStudio, value: studio.name),
          _Row(label: l10n.checkoutDate, value: ViennaTime.formatLongWeekdayDate(draft.day.noon)),
          _Row(label: l10n.checkoutTime, value: '${formatMinutes(draft.start)} – ${formatMinutes(draft.end)}'),
          _Row(label: l10n.checkoutDuration, value: formatDuration(l10n, draft.minutes)),
          if (rate != null && rate > 0) ...[
            const Divider(height: BcubeSpacing.lg, color: BcubeColors.fieldStroke),
            _Row(label: l10n.checkoutTotal, value: formatEuro(priceCents(rate, draft.minutes)), emphasized: true),
          ],
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value, this.emphasized = false});

  final String label;
  final String value;
  final bool emphasized;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 96, child: Text(label, style: BcubeTextStyles.caption)),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: emphasized ? BcubeTextStyles.headline.copyWith(color: BcubeColors.accent) : BcubeTextStyles.body,
          ),
        ),
      ],
    ),
  );
}
