import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/bookings/booking_repository.dart';
import '../../../core/models/booking.dart';
import '../../../core/models/payment.dart';
import '../../../core/models/studio.dart';
import '../../../core/payments/payment_repository.dart';
import '../../../core/payments/payment_sheet.dart';
import '../../../core/session/session_controller.dart';
import 'studio_providers.dart';

/// Where the checkout of one booking stands.
enum CheckoutStep {
  /// Summary, voucher and the book button.
  review,

  /// Stripe's sheet is open.
  paying,

  /// Paid (or card checked); waiting for the backend to confirm the booking (Stripe webhook).
  confirming,

  /// The booking exists but is not paid: pay again or discard it.
  awaitingPayment,

  /// Finished; the screen leaves with [CheckoutState.outcome].
  done,
}

enum CheckoutOutcome {
  /// Booked and confirmed (free, voucher-covered or paid).
  booked,

  /// Paid, but the confirmation took longer than the polling window; it usually follows shortly.
  confirmationPending,

  /// The unpaid booking was cancelled; the user stays on the checkout.
  discarded,
}

/// Failures that are not an ApiException or a PaymentSheetException.
enum CheckoutProblem {
  /// The backend marked the booking FAILED after the payment.
  paymentNotConfirmed,
}

class CheckoutState {
  const CheckoutState({
    this.step = CheckoutStep.review,
    this.busy = false,
    this.voucher,
    this.validatingVoucher = false,
    this.voucherError,
    this.booking,
    this.error,
    this.outcome,
    this.message,
  });

  final CheckoutStep step;

  /// A request (book, discard) is running.
  final bool busy;

  final VoucherPreview? voucher;
  final bool validatingVoucher;
  final Object? voucherError;

  /// The created booking while it still needs payment.
  final Booking? booking;

  /// The last failure: ApiException, PaymentSheetException or [CheckoutProblem].
  final Object? error;

  /// Set together with [CheckoutStep.done], and for [CheckoutOutcome.discarded].
  final CheckoutOutcome? outcome;

  /// The backend's success message for [CheckoutOutcome.booked].
  final String? message;

  /// A card check only (SetupIntent): the voucher covers everything, nothing is charged.
  bool get isCardCheck => booking?.amountDueCents == 0;

  CheckoutState copyWith({
    CheckoutStep? step,
    bool? busy,
    VoucherPreview? Function()? voucher,
    bool? validatingVoucher,
    Object? Function()? voucherError,
    Booking? Function()? booking,
    Object? Function()? error,
    CheckoutOutcome? Function()? outcome,
    String? Function()? message,
  }) => CheckoutState(
    step: step ?? this.step,
    busy: busy ?? this.busy,
    voucher: voucher == null ? this.voucher : voucher(),
    validatingVoucher: validatingVoucher ?? this.validatingVoucher,
    voucherError: voucherError == null ? this.voucherError : voucherError(),
    booking: booking == null ? this.booking : booking(),
    error: error == null ? this.error : error(),
    outcome: outcome == null ? this.outcome : outcome(),
    message: message == null ? this.message : message(),
  );
}

/// How often and how long to ask the backend whether a paid booking is confirmed (the web app
/// uses the same 2 s / 15 s). Tests shorten it.
typedef ConfirmationPolling = ({Duration interval, int attempts});

final confirmationPollingProvider = Provider<ConfirmationPolling>(
  (ref) => (interval: const Duration(seconds: 2), attempts: 15),
);

/// The checkout of the draft booking of one studio: voucher, booking, Stripe payment or card
/// check, then waiting for the confirmation. Same flow as the web app's booking payment step.
class CheckoutController extends Notifier<CheckoutState> {
  CheckoutController(this.studioId);

  final int studioId;

  @override
  CheckoutState build() => const CheckoutState();

  BookingRepository get _bookings => ref.read(bookingRepositoryProvider);
  PaymentRepository get _payments => ref.read(paymentRepositoryProvider);

  Future<void> applyVoucher({required String code, required Studio studio, required int minutes}) async {
    final user = ref.read(sessionControllerProvider).value?.user;
    final rate = studio.hourlyRateCents;
    if (user == null || rate == null || code.trim().isEmpty || state.validatingVoucher) return;
    state = state.copyWith(validatingVoucher: true, voucherError: () => null);
    try {
      final preview = await _payments.validateVoucher(
        code: code,
        userId: user.id,
        hourlyRateCents: rate,
        minutes: minutes,
      );
      if (!ref.mounted) return;
      state = state.copyWith(validatingVoucher: false, voucher: () => preview);
    } on Exception catch (error) {
      if (!ref.mounted) return;
      state = state.copyWith(validatingVoucher: false, voucher: () => null, voucherError: () => error);
    }
  }

  void removeVoucher() => state = state.copyWith(voucher: () => null, voucherError: () => null);

  /// Creates the booking; pays right away when something is owed.
  Future<void> book({required Studio studio, required BookingDraft draft}) async {
    final user = ref.read(sessionControllerProvider).value?.user;
    if (user == null || state.busy || state.step != CheckoutStep.review) return;
    state = state.copyWith(busy: true, error: () => null, outcome: () => null);
    final ({Booking booking, String message}) created;
    try {
      created = await _bookings.createBooking(
        user: user,
        studio: studio,
        date: draft.day,
        startMinutes: draft.start,
        endMinutes: draft.end,
        voucherCode: state.voucher?.code,
      );
    } on Exception catch (error) {
      _invalidateAvailability();
      if (ref.mounted) state = state.copyWith(busy: false, error: () => error);
      return;
    }
    // The cube's occupied times changed either way.
    _invalidateAvailability();
    if (!ref.mounted) return;
    _bookedMessage = created.message;
    if (!created.booking.needsPayment) {
      _finish(CheckoutOutcome.booked);
      return;
    }
    state = state.copyWith(busy: false, booking: () => created.booking);
    await pay();
  }

  String? _bookedMessage;

  /// Opens Stripe's sheet for the created booking (again, after a cancel or a declined card).
  Future<void> pay() async {
    final booking = state.booking;
    final secret = booking?.clientSecret;
    if (booking == null || secret == null || state.step == CheckoutStep.paying) return;
    final cardCheck = state.isCardCheck;
    state = state.copyWith(step: CheckoutStep.paying, error: () => null, outcome: () => null);
    try {
      // Saved cards only for a payment (a card check needs a card entered, and saves none).
      final customer = cardCheck ? null : await _payments.walletSession(booking.id);
      if (!ref.mounted) return;
      final result = await ref
          .read(paymentSheetProvider)
          .present(
            clientSecret: secret,
            setupOnly: cardCheck,
            customer: customer,
            user: ref.read(sessionControllerProvider).value?.user,
          );
      if (!ref.mounted) return;
      if (result == PaymentSheetResult.canceled) {
        state = state.copyWith(step: CheckoutStep.awaitingPayment);
        return;
      }
      state = state.copyWith(step: CheckoutStep.confirming);
      // A card check is confirmed by the backend itself (fingerprint check), not by a webhook.
      if (cardCheck) await _payments.confirmCardVerification(booking.id);
      await _awaitConfirmation(booking.id);
    } on Exception catch (error) {
      if (ref.mounted) state = state.copyWith(step: CheckoutStep.awaitingPayment, error: () => error);
    }
  }

  Future<void> _awaitConfirmation(int bookingId) async {
    final polling = ref.read(confirmationPollingProvider);
    for (var attempt = 0; attempt < polling.attempts; attempt++) {
      if (attempt > 0) await Future<void>.delayed(polling.interval);
      if (!ref.mounted) return;
      final BookingStatus status;
      try {
        // payment-service asks Stripe first (as on the web): no need to wait for the webhook.
        try {
          await _payments.syncWithStripe(bookingId);
        } on Exception {
          // Reading the booking still tells.
        }
        status = (await _bookings.getBooking(bookingId)).status;
      } on Exception {
        continue; // A failed lookup is retried like a pending one.
      }
      if (!ref.mounted) return;
      if (status == BookingStatus.confirmed || status == BookingStatus.done) {
        _finish(CheckoutOutcome.booked);
        return;
      }
      if (status == BookingStatus.failed || status == BookingStatus.cancelled) {
        _invalidateAvailability();
        state = CheckoutState(voucher: state.voucher, error: CheckoutProblem.paymentNotConfirmed);
        return;
      }
    }
    _finish(CheckoutOutcome.confirmationPending);
  }

  /// Cancels the unpaid booking, which frees its time again (the web app does the same when
  /// the payment step is left).
  Future<void> discard() async {
    final booking = state.booking;
    if (booking == null || state.busy) return;
    state = state.copyWith(busy: true, error: () => null);
    try {
      await _bookings.cancelBooking(booking.id);
    } on Exception catch (error) {
      if (ref.mounted) state = state.copyWith(busy: false, error: () => error);
      return;
    }
    _invalidateAvailability();
    if (!ref.mounted) return;
    state = CheckoutState(voucher: state.voucher, outcome: CheckoutOutcome.discarded);
  }

  void _finish(CheckoutOutcome outcome) {
    _invalidateAvailability();
    state = CheckoutState(step: CheckoutStep.done, outcome: outcome, message: _bookedMessage);
  }

  void _invalidateAvailability() {
    if (ref.mounted) ref.invalidate(bookingAvailabilityProvider(studioId));
  }
}

/// One checkout per studio; reset when the checkout screen is left.
final checkoutControllerProvider = NotifierProvider.autoDispose.family<CheckoutController, CheckoutState, int>(
  CheckoutController.new,
);
