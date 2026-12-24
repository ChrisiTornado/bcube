import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_messenger.dart';
import '../../../app/routes.dart';
import '../../../app/theme.dart';
import '../../../core/bookings/booking_repository.dart';
import '../../../core/models/payment.dart';
import '../../../core/models/studio.dart';
import '../../../core/payments/payment_sheet.dart';
import '../../../core/rules/rules.dart';
import '../../../core/time/vienna_time.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/format/formatters.dart';
import '../../../shared/forms/form_widgets.dart';
import '../../../shared/widgets/bcube_card.dart';
import '../../../shared/widgets/buttons.dart';
import '../../../shared/widgets/detail_row.dart';
import '../../../shared/widgets/headers.dart';
import '../../../shared/widgets/screens.dart';
import '../../payments/application/payment_providers.dart';
import '../../bookings/application/booking_providers.dart';
import '../application/checkout_controller.dart';
import '../application/studio_providers.dart';

/// Summary of the chosen cube, day and time with the price and an optional voucher, then the
/// booking and, when something is owed, Stripe's payment sheet (or a card check).
class BookingCheckoutScreen extends ConsumerStatefulWidget {
  const BookingCheckoutScreen({super.key, required this.studioId});

  final int studioId;

  @override
  ConsumerState<BookingCheckoutScreen> createState() => _BookingCheckoutScreenState();
}

class _BookingCheckoutScreenState extends ConsumerState<BookingCheckoutScreen> {
  /// Back was pressed while a booking waited for payment: leave once it is discarded.
  bool _leaveAfterDiscard = false;

  int get _id => widget.studioId;

  CheckoutController get _checkout => ref.read(checkoutControllerProvider(_id).notifier);

  void _onChange(CheckoutState? previous, CheckoutState next) {
    final outcome = next.outcome;
    if (outcome == null || outcome == previous?.outcome) return;
    final l10n = AppLocalizations.of(context);
    switch (outcome) {
      case CheckoutOutcome.booked || CheckoutOutcome.confirmationPending:
        ref.read(bookingDraftProvider(_id).notifier).clear();
        showAppMessage(
          ref,
          outcome == CheckoutOutcome.booked ? next.message ?? l10n.checkoutBook : l10n.checkoutConfirmationPending,
        );
        // Show it in the bookings tab. First put the Cubes tab back on its list: tabs keep
        // their stack, and it would otherwise show this checkout.
        refreshBookings(ref);
        final router = GoRouter.of(context);
        router.go(AppRoutes.studios);
        WidgetsBinding.instance.addPostFrameCallback((_) => router.go(AppRoutes.bookings));
      case CheckoutOutcome.discarded:
        showAppMessage(ref, l10n.checkoutDiscarded);
        if (_leaveAfterDiscard) context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final studio = ref.watch(studioProvider(_id)).value;
    final draft = ref.watch(bookingDraftProvider(_id));
    final checkout = ref.watch(checkoutControllerProvider(_id));
    ref.listen(checkoutControllerProvider(_id), _onChange);

    // Opened without a selection (e.g. a deep link): back to the picker.
    if (studio == null || draft == null) {
      if (checkout.step != CheckoutStep.done) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) context.go(AppRoutes.studioDetail(_id));
        });
      }
      return const SizedBox.shrink();
    }

    final baseCents = priceCents(studio.hourlyRateCents ?? 0, draft.minutes);
    final voucher = checkout.voucher;
    final totalCents = voucher?.finalAmountCents ?? baseCents;
    final policy = ref.watch(bookingPolicyProvider).value;

    return PopScope(
      // An unpaid booking is discarded on the way out (frees the time, as on the web); while
      // Stripe or the confirmation runs, leaving is not possible.
      canPop: checkout.step == CheckoutStep.review || checkout.step == CheckoutStep.done,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || checkout.step != CheckoutStep.awaitingPayment) return;
        _leaveAfterDiscard = true;
        _checkout.discard();
      },
      child: DetailPage(
        title: l10n.checkoutTitle,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(BcubeSpacing.md, BcubeSpacing.xs, BcubeSpacing.md, BcubeSpacing.xl),
          children: [
            _Summary(studio: studio, draft: draft, baseCents: baseCents, voucher: voucher),
            const SizedBox(height: BcubeSpacing.md),
            ...switch (checkout.step) {
              CheckoutStep.review => [
                if (baseCents > 0) ...[
                  _VoucherCard(studio: studio, minutes: draft.minutes),
                  const SizedBox(height: BcubeSpacing.md),
                ],
                BcubePrimaryButton(
                  label: totalCents > 0 ? l10n.checkoutBookPaid : l10n.checkoutBook,
                  loading: checkout.busy,
                  onPressed: checkout.validatingVoucher ? null : () => _checkout.book(studio: studio, draft: draft),
                ),
                FormErrorText(checkout.error, message: _problemText(l10n, checkout.error)),
                if (baseCents > 0 && policy != null) ...[
                  const SizedBox(height: BcubeSpacing.sm),
                  Text(
                    l10n.checkoutCancellationNote(
                      policy.fullRefundHoursBefore,
                      policy.lateRefundPercent,
                      policy.noRefundHoursBefore,
                    ),
                    style: BcubeTextStyles.caption,
                    textAlign: TextAlign.center,
                  ),
                ],
              ],
              CheckoutStep.paying || CheckoutStep.confirming || CheckoutStep.done => [
                _Progress(text: checkout.step == CheckoutStep.paying ? l10n.checkoutPaying : l10n.checkoutConfirming),
              ],
              CheckoutStep.awaitingPayment => [_AwaitingPayment(state: checkout, controller: _checkout)],
            },
          ],
        ),
      ),
    );
  }
}

/// Text for failures that are not ApiExceptions; null lets FormErrorText describe the error.
String? _problemText(AppLocalizations l10n, Object? error) => switch (error) {
  CheckoutProblem.paymentNotConfirmed => l10n.checkoutPaymentNotConfirmed,
  PaymentSheetException(:final message) => message ?? l10n.checkoutPaymentFailed,
  _ => null,
};

class _Summary extends StatelessWidget {
  const _Summary({required this.studio, required this.draft, required this.baseCents, required this.voucher});

  final Studio studio;
  final BookingDraft draft;
  final int baseCents;
  final VoucherPreview? voucher;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final voucher = this.voucher;
    return BcubeCard(
      child: Column(
        children: [
          DetailRow(label: l10n.checkoutStudio, value: studio.name),
          DetailRow(label: l10n.checkoutDate, value: ViennaTime.formatLongWeekdayDate(draft.day.noon)),
          DetailRow(label: l10n.checkoutTime, value: '${formatMinutes(draft.start)} – ${formatMinutes(draft.end)}'),
          DetailRow(label: l10n.checkoutDuration, value: formatDuration(l10n, draft.minutes)),
          if (baseCents > 0) ...[
            const Divider(height: BcubeSpacing.lg, color: BcubeColors.fieldStroke),
            if (voucher != null)
              DetailRow(
                label: l10n.checkoutDiscount(voucher.code),
                value: '−${formatEuro(voucher.discountAmountCents)}',
              ),
            DetailRow(
              label: l10n.checkoutTotal,
              value: formatEuro(voucher?.finalAmountCents ?? baseCents),
              emphasized: true,
            ),
          ],
        ],
      ),
    );
  }
}

/// Code field plus the user's own vouchers as chips (web: booking payment step).
class _VoucherCard extends ConsumerStatefulWidget {
  const _VoucherCard({required this.studio, required this.minutes});

  final Studio studio;
  final int minutes;

  @override
  ConsumerState<_VoucherCard> createState() => _VoucherCardState();
}

class _VoucherCardState extends ConsumerState<_VoucherCard> {
  final _code = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  CheckoutController get _checkout => ref.read(checkoutControllerProvider(widget.studio.id).notifier);

  void _apply(String code) {
    _code.text = code;
    FocusScope.of(context).unfocus();
    _checkout.applyVoucher(code: code, studio: widget.studio, minutes: widget.minutes);
  }

  void _remove() {
    _code.clear();
    _checkout.removeVoucher();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final checkout = ref.watch(checkoutControllerProvider(widget.studio.id));
    final applied = checkout.voucher;
    final available = ref.watch(availableVouchersProvider).value ?? const <Voucher>[];

    return BcubeCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionEyebrow(title: l10n.checkoutVoucherTitle),
          const SizedBox(height: BcubeSpacing.sm),
          if (applied != null)
            Row(
              children: [
                const Icon(Icons.check_circle_rounded, color: BcubeColors.success, size: 20),
                const SizedBox(width: BcubeSpacing.xs),
                Expanded(
                  child: Text(
                    l10n.checkoutVoucherApplied(applied.code, formatEuro(applied.discountAmountCents)),
                    style: BcubeTextStyles.body,
                  ),
                ),
                IconButton(
                  tooltip: l10n.checkoutVoucherRemove,
                  onPressed: _remove,
                  icon: const Icon(Icons.close_rounded, color: BcubeColors.textSecondary),
                ),
              ],
            )
          else ...[
            if (available.isNotEmpty) ...[
              Wrap(
                spacing: BcubeSpacing.xs,
                runSpacing: BcubeSpacing.xs,
                children: [
                  for (final voucher in available)
                    ActionChip(
                      avatar: const Icon(Icons.local_offer_rounded, size: 16, color: BcubeColors.accent),
                      label: Text(voucher.name),
                      onPressed: checkout.validatingVoucher ? null : () => _apply(voucher.code),
                    ),
                ],
              ),
              const SizedBox(height: BcubeSpacing.sm),
            ],
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _code,
                    textCapitalization: TextCapitalization.characters,
                    autocorrect: false,
                    textInputAction: TextInputAction.done,
                    decoration: InputDecoration(labelText: l10n.checkoutVoucherField),
                    onSubmitted: _apply,
                  ),
                ),
                const SizedBox(width: BcubeSpacing.sm),
                SizedBox(
                  width: 120,
                  child: BcubeSecondaryButton(
                    label: l10n.checkoutVoucherApply,
                    loading: checkout.validatingVoucher,
                    onPressed: () => _apply(_code.text),
                  ),
                ),
              ],
            ),
          ],
          FormErrorText(checkout.voucherError),
        ],
      ),
    );
  }
}

class _Progress extends StatelessWidget {
  const _Progress({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => BcubeCard(
    child: Row(
      children: [
        const SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2.4)),
        const SizedBox(width: BcubeSpacing.md),
        Expanded(child: Text(text, style: BcubeTextStyles.body)),
      ],
    ),
  );
}

/// The booking exists but is not paid (sheet closed, card declined): pay again or discard.
class _AwaitingPayment extends ConsumerWidget {
  const _AwaitingPayment({required this.state, required this.controller});

  final CheckoutState state;
  final CheckoutController controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final cardCheck = state.isCardCheck;
    final holdMinutes = ref.watch(bookingPolicyProvider).value?.paymentHoldMinutes;
    return BcubeCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(cardCheck ? l10n.checkoutCardCheckTitle : l10n.checkoutPaymentTitle, style: BcubeTextStyles.headline),
          const SizedBox(height: BcubeSpacing.sm),
          Text(
            cardCheck
                ? l10n.checkoutCardCheckMessage
                : l10n.checkoutPaymentMessage(formatEuro(state.booking?.amountDueCents ?? 0)),
            style: BcubeTextStyles.bodySecondary,
          ),
          if (holdMinutes != null) ...[
            const SizedBox(height: BcubeSpacing.xs),
            Text(l10n.checkoutHoldNote(holdMinutes), style: BcubeTextStyles.caption),
          ],
          const SizedBox(height: BcubeSpacing.md),
          BcubePrimaryButton(
            label: cardCheck ? l10n.checkoutCheckCard : l10n.checkoutPay,
            onPressed: state.busy ? null : controller.pay,
          ),
          const SizedBox(height: BcubeSpacing.sm),
          BcubeSecondaryButton(
            label: l10n.checkoutDiscard,
            loading: state.busy,
            foreground: BcubeColors.danger,
            onPressed: controller.discard,
          ),
          FormErrorText(state.error, message: _problemText(l10n, state.error)),
        ],
      ),
    );
  }
}
