import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_messenger.dart';
import '../../../app/theme.dart';
import '../../../core/rules/rules.dart';
import '../../../core/models/booking.dart';
import '../../../core/models/payment.dart';
import '../../../core/models/user.dart';
import '../../../core/session/session_controller.dart';
import '../../../core/bookings/booking_repository.dart';
import '../../../core/network/api_error_text.dart';
import '../../../core/payments/payment_repository.dart';
import '../../../core/time/clock.dart';
import '../../../core/time/vienna_time.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/format/formatters.dart';
import '../../../shared/widgets/async_value_view.dart';
import '../../../shared/widgets/bcube_card.dart';
import '../../../shared/widgets/buttons.dart';
import '../../../shared/widgets/detail_row.dart';
import '../../../shared/widgets/dialogs.dart';
import '../../../shared/widgets/headers.dart';
import '../../../shared/widgets/screens.dart';
import '../../payments/application/payment_providers.dart';
import '../../payments/presentation/invoice_button.dart';
import '../application/offline_access.dart';
import '../../payments/presentation/payment_status_text.dart';
import '../../studios/application/studio_providers.dart';
import '../../studios/presentation/widgets/studio_image.dart';
import '../application/booking_providers.dart';
import '../domain/booking_rules.dart';
import '../domain/booking_visit.dart';
import 'booking_status_text.dart';

/// One booking: where and when, the access code, what was paid (invoice) and cancellation
/// (web: booking details).
class BookingDetailScreen extends ConsumerWidget {
  const BookingDetailScreen({super.key, required this.bookingId});

  final int bookingId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    // The door code goes onto the phone as soon as the server sends it (also before the check-in).
    ref.listen(bookingProvider(bookingId), (_, next) {
      if (next.value case final booking?) unawaited(ref.read(offlineAccessProvider.notifier).keep(booking));
    });
    final offline = ref.watch(offlineAccessProvider).value;
    final pass = offline?.passes[bookingId];
    final value = ref.watch(bookingProvider(bookingId));
    // No signal: what the phone kept is enough to check in and open the door.
    if (value.hasError && !value.hasValue && pass != null) {
      return DetailPage(
        title: l10n.bookingDetailTitle(bookingId),
        child: _OfflinePass(pass: pass),
      );
    }
    return DetailPage(
      title: l10n.bookingDetailTitle(bookingId),
      child: AsyncValueView(
        value: value.whenData((booking) => _withOfflineVisit(booking, pass, ref.watch(clockProvider)())),
        loadingMessage: l10n.bookingDetailLoading,
        onRetry: () => ref.invalidate(bookingProvider(bookingId)),
        data: (booking) => RefreshIndicator(
          onRefresh: () {
            ref.invalidate(bookingPaymentProvider(bookingId));
            return ref.refresh(bookingProvider(bookingId).future);
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(BcubeSpacing.md, BcubeSpacing.xs, BcubeSpacing.md, BcubeSpacing.xl),
            children: [
              _Overview(booking: booking),
              if (offline != null &&
                  (offline.isPending(bookingId, checkOut: false) || offline.isPending(bookingId, checkOut: true))) ...[
                const SizedBox(height: BcubeSpacing.md),
                _PendingNote(),
              ],
              if (BookingRules.showsAccessCode(booking)) ...[
                const SizedBox(height: BcubeSpacing.md),
                _AccessCode(
                  code: booking.accessCode!,
                  validFrom: booking.accessCodeValidFrom,
                  validUntil: booking.accessCodeValidUntil,
                ),
              ],
              if (booking.accessCode == null &&
                  booking.accessCodePending &&
                  booking.status == BookingStatus.confirmed) ...[
                const SizedBox(height: BcubeSpacing.md),
                BcubeCard(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.hourglass_top_rounded, color: BcubeColors.accent),
                      const SizedBox(width: BcubeSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(l10n.accessCodePendingTitle, style: BcubeTextStyles.headline),
                            const SizedBox(height: BcubeSpacing.xs),
                            Text(l10n.accessCodePendingBody, style: BcubeTextStyles.bodySecondary),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (booking.accessInstructions != null) ...[
                const SizedBox(height: BcubeSpacing.md),
                BcubeCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l10n.bookingAccessInstructions, style: BcubeTextStyles.headline),
                      const SizedBox(height: BcubeSpacing.sm),
                      Text(booking.accessInstructions!, style: BcubeTextStyles.bodySecondary),
                    ],
                  ),
                ),
              ],
              if (!ref.watch(sessionControllerProvider.select((session) => session.value?.user.isAdmin ?? false)))
                _VisitSection(booking: booking),
              if (ref.watch(sessionControllerProvider.select((session) => session.value?.user.isAdmin ?? false))) ...[
                const SizedBox(height: BcubeSpacing.md),
                _Customer(user: booking.user),
              ],
              const SizedBox(height: BcubeSpacing.md),
              _Details(booking: booking, payment: ref.watch(bookingPaymentProvider(bookingId)).value),
              if (ref.watch(sessionControllerProvider.select((session) => session.value?.user.isAdmin ?? false)) &&
                  (ref.watch(bookingPaymentProvider(bookingId)).value?.refundableCents ?? 0) > 0) ...[
                const SizedBox(height: BcubeSpacing.md),
                _RefundSection(payment: ref.watch(bookingPaymentProvider(bookingId)).value!),
              ],
              if (BookingRules.canCancel(booking, ref.watch(clockProvider)())) ...[
                const SizedBox(height: BcubeSpacing.lg),
                _CancelSection(booking: booking),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// A check-in/-out made on this phone without signal counts here already (the server follows once
/// it is sent): the next step is offered. A kept code shows once it is time for it.
Booking _withOfflineVisit(Booking booking, DoorPass? pass, DateTime now) {
  if (pass == null) return booking;
  var result = booking;
  if (booking.status == BookingStatus.confirmed && pass.showsCode(now)) {
    result = result.copyWith(accessCode: booking.accessCode ?? pass.code);
  }
  if (booking.checkedInAt == null && pass.checkedInAt != null) {
    result = result.copyWith(checkedInAt: pass.checkedInAt);
  }
  if (booking.checkedOutAt == null && pass.checkedOutAt != null) {
    result = result.copyWith(checkedOutAt: pass.checkedOutAt);
  }
  return result;
}

class _PendingNote extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BcubeCard(
      child: Row(
        children: [
          const Icon(Icons.cloud_upload_rounded, color: BcubeColors.accent),
          const SizedBox(width: BcubeSpacing.sm),
          Expanded(child: Text(l10n.offlinePendingNote, style: BcubeTextStyles.bodySecondary)),
        ],
      ),
    );
  }
}

/// The booking without signal: from the door pass on the phone. The code shows from an hour before
/// the start; check-in works here too (sent later).
class _OfflinePass extends ConsumerWidget {
  const _OfflinePass({required this.pass});

  final DoorPass pass;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final now = ref.watch(clockProvider)();
    // The time the server's rules gave when the pass was kept; without it, from the start.
    final checkInOpen = !now.isBefore(pass.checkInOpensAt ?? pass.start) && now.isBefore(pass.end);
    final path = GoRouterState.of(context).uri.path;
    return ListView(
      padding: const EdgeInsets.fromLTRB(BcubeSpacing.md, BcubeSpacing.xs, BcubeSpacing.md, BcubeSpacing.xl),
      children: [
        BcubeCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.wifi_off_rounded, color: BcubeColors.accent),
                  const SizedBox(width: BcubeSpacing.sm),
                  Expanded(child: Text(l10n.offlinePassTitle, style: BcubeTextStyles.headline)),
                ],
              ),
              const SizedBox(height: BcubeSpacing.sm),
              Text(
                '${pass.studioName} · ${ViennaTime.formatDate(pass.start)} · '
                '${ViennaTime.formatTime(pass.start)}–${ViennaTime.formatTime(pass.end)}',
                style: BcubeTextStyles.body,
              ),
              const SizedBox(height: BcubeSpacing.xs),
              Text(l10n.offlinePassHint, style: BcubeTextStyles.bodySecondary),
            ],
          ),
        ),
        const SizedBox(height: BcubeSpacing.md),
        if (pass.showsCode(now)) ...[
          _AccessCode(code: pass.code, validFrom: pass.validFrom, validUntil: pass.validUntil),
          const SizedBox(height: BcubeSpacing.md),
        ],
        if (pass.checkedInAt != null) ...[
          _PendingNote(),
          if (pass.checkedOutAt == null) ...[
            const SizedBox(height: BcubeSpacing.md),
            BcubeSecondaryButton(
              label: l10n.visitCheckOut,
              icon: Icons.logout_rounded,
              onPressed: () => context.go('$path/check-out'),
            ),
          ],
        ] else if (checkInOpen)
          BcubePrimaryButton(
            label: l10n.visitCheckIn,
            icon: Icons.login_rounded,
            onPressed: () => context.go('$path/check-in'),
          )
        else
          Text(l10n.visitCodeAfterCheckIn, style: BcubeTextStyles.bodySecondary),
      ],
    );
  }
}

class _Overview extends ConsumerWidget {
  const _Overview({required this.booking});

  final Booking booking;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final studioId = booking.studio?.id;
    // booking-service sends the studio without image URLs.
    final thumbnail = studioId == null ? null : ref.watch(studioProvider(studioId)).value?.thumbnailUrl;
    return BcubeCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 16 / 9,
            child: StudioImage(path: thumbnail),
          ),
          Padding(
            padding: const EdgeInsets.all(BcubeSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(booking.studioName(l10n), style: BcubeTextStyles.title),
                const SizedBox(height: BcubeSpacing.sm),
                BcubeTag(label: booking.statusLabel(l10n), icon: Icons.circle, color: booking.status.color),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AccessCode extends ConsumerWidget {
  const _AccessCode({required this.code, this.validFrom, this.validUntil});

  final String code;
  final DateTime? validFrom;
  final DateTime? validUntil;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return BcubeCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.lock_open_rounded, color: BcubeColors.accent, size: 20),
              const SizedBox(width: BcubeSpacing.xs),
              Expanded(child: Text(l10n.bookingAccessCode, style: BcubeTextStyles.headline)),
              IconButton(
                tooltip: l10n.bookingAccessCodeCopy,
                icon: const Icon(Icons.copy_rounded, color: BcubeColors.textSecondary),
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: code));
                  showAppMessage(ref, l10n.bookingAccessCodeCopied);
                },
              ),
            ],
          ),
          const SizedBox(height: BcubeSpacing.xs),
          SelectableText(
            code,
            style: BcubeTextStyles.title.copyWith(
              color: BcubeColors.accent,
              fontSize: 32,
              letterSpacing: 6,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          if (validFrom case final from?)
            if (validUntil case final until?) ...[
              const SizedBox(height: BcubeSpacing.xs),
              Text(
                l10n.bookingAccessCodeValidity(_validityMoment(from), _validityMoment(until)),
                style: BcubeTextStyles.body,
              ),
            ],
          const SizedBox(height: BcubeSpacing.xs),
          Text(l10n.bookingAccessCodeHint, style: BcubeTextStyles.caption),
        ],
      ),
    );
  }
}

/// Admins: who booked it (web: "Kundendaten").
class _Customer extends StatelessWidget {
  const _Customer({required this.user});

  final User? user;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final user = this.user;
    return BcubeCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionEyebrow(title: l10n.bookingCustomer),
          const SizedBox(height: BcubeSpacing.xs),
          if (user == null)
            Text(l10n.bookingCustomerDeleted, style: BcubeTextStyles.bodySecondary)
          else ...[
            DetailRow(label: l10n.bookingCustomerId, value: '${user.id}'),
            DetailRow(label: l10n.bookingCustomerName, value: user.displayName),
            DetailRow(label: l10n.emailLabel, value: user.email),
            if ((user.phone ?? '').isNotEmpty) DetailRow(label: l10n.phoneLabel, value: user.phone!),
          ],
        ],
      ),
    );
  }
}

class _Details extends StatelessWidget {
  const _Details({required this.booking, required this.payment});

  final Booking booking;
  final Payment? payment;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final address = booking.studio?.address ?? '';
    final createdAt = booking.createdAt;
    final payment = this.payment;
    final refunded = payment?.refundedAmountCents ?? 0;
    return BcubeCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DetailRow(label: l10n.bookingDetailDate, value: ViennaTime.formatLongWeekdayDate(booking.start)),
          DetailRow(
            label: l10n.bookingDetailTime,
            value: l10n.bookingTimeRange(ViennaTime.formatTime(booking.start), ViennaTime.formatTime(booking.end)),
          ),
          if (address.isNotEmpty) DetailRow(label: l10n.bookingDetailAddress, value: address),
          if (createdAt != null)
            DetailRow(
              label: l10n.bookingDetailCreatedAt,
              value: '${ViennaTime.formatBookingDate(createdAt)}, ${ViennaTime.formatTime(createdAt)}',
            ),
          if (booking.checkedInAt case final checkedIn?)
            DetailRow(label: l10n.visitDetailCheckedIn, value: _dayAndTime(checkedIn)),
          if (booking.checkedOutAt case final checkedOut?)
            DetailRow(label: l10n.visitDetailCheckedOut, value: _dayAndTime(checkedOut)),
          if (payment != null) ...[
            DetailRow(label: l10n.bookingDetailPaid, value: formatEuro(payment.finalAmountCents), emphasized: true),
            const SizedBox(height: BcubeSpacing.xs),
            Wrap(
              spacing: BcubeSpacing.xs,
              runSpacing: BcubeSpacing.xs,
              children: [
                BcubeTag(label: payment.status.label(l10n), icon: Icons.circle, color: payment.status.color),
                if (refunded > 0)
                  BcubeTag(label: l10n.paymentsRefunded(formatEuro(refunded)), icon: Icons.undo_rounded),
              ],
            ),
            if (payment.hasInvoice) ...[const SizedBox(height: BcubeSpacing.md), InvoiceButton(payment: payment)],
          ],
        ],
      ),
    );
  }
}

String _dayAndTime(DateTime instant) => '${ViennaTime.formatBookingDate(instant)}, ${ViennaTime.formatTime(instant)}';

/// Customers: when the check-in opens, the check-in itself (which reveals the code) and the
/// check-out. Rebuilds every 30 s, so the buttons appear when their time comes.
class _VisitSection extends ConsumerStatefulWidget {
  const _VisitSection({required this.booking});

  final Booking booking;

  @override
  ConsumerState<_VisitSection> createState() => _VisitSectionState();
}

class _VisitSectionState extends ConsumerState<_VisitSection> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  void _open(String step) => context.go('${GoRouterState.of(context).uri.path}/$step');

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final policy = ref.watch(bookingPolicyProvider).value;
    if (policy == null) return const SizedBox.shrink();
    final booking = widget.booking;
    final now = ref.watch(clockProvider)();
    final card = switch (visitStage(booking, policy, now)) {
      VisitStage.upcoming => _VisitCard(
        icon: Icons.lock_clock_rounded,
        title: l10n.visitCheckInOpensAt(
          ViennaTime.formatTime(booking.checkInOpensAt ?? policy.checkInOpensAt(booking.start)),
        ),
        message: l10n.visitCodeAfterCheckIn,
      ),
      // The check-in opens by itself once the code is entered at the door (visit gate); the button
      // is the way out when the lock cannot report it, ten minutes into the booking.
      VisitStage.checkIn
          when booking.doorEntryAt == null && now.isBefore(booking.start.add(const Duration(minutes: 10))) =>
        _VisitCard(icon: Icons.dialpad_rounded, title: l10n.visitCheckInTitle, message: l10n.visitEnterCodeFirst),
      VisitStage.checkIn => _VisitCard(
        icon: Icons.login_rounded,
        title: l10n.visitCheckInTitle,
        message: l10n.visitCheckInHint,
        action: BcubePrimaryButton(
          label: l10n.visitCheckIn,
          icon: Icons.login_rounded,
          onPressed: () => _open('check-in'),
        ),
      ),
      VisitStage.inSession => _VisitCard(
        icon: Icons.logout_rounded,
        title: l10n.visitCheckOutTitle,
        message: '${l10n.visitCheckedInAt(ViennaTime.formatTime(booking.checkedInAt!))}. ${l10n.visitCheckOutHint}',
        action: BcubeSecondaryButton(
          label: l10n.visitCheckOut,
          icon: Icons.logout_rounded,
          onPressed: () => _open('check-out'),
        ),
      ),
      VisitStage.none || VisitStage.finished => null,
    };
    if (card == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: BcubeSpacing.md),
      child: card,
    );
  }
}

class _VisitCard extends StatelessWidget {
  const _VisitCard({required this.icon, required this.title, required this.message, this.action});

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => BcubeCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(icon, color: BcubeColors.accent, size: 20),
            const SizedBox(width: BcubeSpacing.xs),
            Expanded(child: Text(title, style: BcubeTextStyles.headline)),
          ],
        ),
        const SizedBox(height: BcubeSpacing.xs),
        Text(message, style: BcubeTextStyles.bodySecondary),
        if (action != null) ...[const SizedBox(height: BcubeSpacing.md), action!],
      ],
    ),
  );
}

class _CancelSection extends ConsumerStatefulWidget {
  const _CancelSection({required this.booking});

  final Booking booking;

  @override
  ConsumerState<_CancelSection> createState() => _CancelSectionState();
}

class _CancelSectionState extends ConsumerState<_CancelSection> {
  bool _cancelling = false;

  Future<void> _cancel() async {
    final l10n = AppLocalizations.of(context);
    final booking = widget.booking;
    final payment = ref.read(bookingPaymentProvider(booking.id)).value;
    final paid = payment != null && payment.status == PaymentStatus.succeeded && payment.finalAmountCents > 0;
    final now = ref.read(clockProvider)();
    // The storno rule comes from booking-service; without it the dialog leaves the share out
    // (the backend applies it either way and says so in its answer).
    BookingPolicy? policy;
    if (paid) {
      try {
        policy = await ref.read(bookingPolicyProvider.future);
      } on Object {
        policy = null;
      }
      if (!mounted) return;
    }
    final message = [
      l10n.bookingCancelMessage(booking.studioName(l10n), ViennaTime.formatLongWeekdayDate(booking.start)),
      if (policy != null) l10n.bookingCancelRefund(policy.refundPercent(booking.start, now)),
    ].join('\n\n');
    final confirmed = await showConfirmDialog(
      context,
      title: l10n.bookingCancelTitle,
      message: message,
      confirmLabel: l10n.bookingCancelConfirm,
      dismissLabel: l10n.bookingCancelKeep,
      destructive: true,
    );
    if (!confirmed || !mounted) return;

    setState(() => _cancelling = true);
    try {
      final result = await ref.read(bookingRepositoryProvider).cancelBooking(booking.id);
      showAppMessage(ref, result);
      refreshBookings(ref);
      final studioId = booking.studio?.id;
      if (studioId != null) ref.invalidate(bookingAvailabilityProvider(studioId));
    } on Exception catch (error) {
      showAppMessage(ref, error.describe(l10n));
    } finally {
      if (mounted) setState(() => _cancelling = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BcubeSecondaryButton(
          label: l10n.bookingCancel,
          icon: Icons.event_busy_rounded,
          foreground: BcubeColors.danger,
          loading: _cancelling,
          onPressed: _cancel,
        ),
        const SizedBox(height: BcubeSpacing.sm),
        Text(l10n.bookingCancelPolicy, style: BcubeTextStyles.caption, textAlign: TextAlign.center),
      ],
    );
  }
}

/// Admin: refund part of a payment without cancelling (goodwill, a fault in the cube). Refunds
/// add up; payment-service caps them at what is left.
class _RefundSection extends ConsumerStatefulWidget {
  const _RefundSection({required this.payment});

  final Payment payment;

  @override
  ConsumerState<_RefundSection> createState() => _RefundSectionState();
}

class _RefundSectionState extends ConsumerState<_RefundSection> {
  static const _choices = [25, 50, 75, 100];
  bool _busy = false;

  int _amountFor(int percent) =>
      ((widget.payment.finalAmountCents * percent) / 100).round().clamp(0, widget.payment.refundableCents);

  Future<int?> _askPercent(AppLocalizations l10n) {
    final payment = widget.payment;
    var percent = 100;
    return showDialog<int>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(l10n.adminRefundTitle),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.adminRefundMessage(
                  formatEuro(payment.finalAmountCents),
                  formatEuro(payment.refundedAmountCents ?? 0),
                ),
              ),
              const SizedBox(height: BcubeSpacing.sm),
              Wrap(
                spacing: BcubeSpacing.xs,
                children: [
                  for (final choice in _choices)
                    ChoiceChip(
                      label: Text('$choice %'),
                      selected: percent == choice,
                      onSelected: (_) => setDialogState(() => percent = choice),
                    ),
                ],
              ),
              const SizedBox(height: BcubeSpacing.sm),
              Text(l10n.adminRefundAmount(formatEuro(_amountFor(percent))), style: BcubeTextStyles.headline),
              const SizedBox(height: BcubeSpacing.xs),
              Text(l10n.adminRefundHint, style: BcubeTextStyles.caption),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l10n.cancel)),
            TextButton(onPressed: () => Navigator.of(context).pop(percent), child: Text(l10n.adminRefund)),
          ],
        ),
      ),
    );
  }

  Future<void> _refund() async {
    final l10n = AppLocalizations.of(context);
    final percent = await _askPercent(l10n);
    if (percent == null || !mounted) return;
    setState(() => _busy = true);
    try {
      await ref.read(paymentRepositoryProvider).refund(widget.payment.bookingId, percent);
      showAppMessage(ref, l10n.adminRefundDone);
      ref.invalidate(bookingPaymentProvider(widget.payment.bookingId));
      ref.invalidate(paymentsPageProvider);
    } on Exception catch (error) {
      showAppMessage(ref, error.describe(l10n));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BcubeSecondaryButton(label: l10n.adminRefund, icon: Icons.undo_rounded, loading: _busy, onPressed: _refund);
  }
}

/// "12.11.2026, 14:00" (Vienna time).
String _validityMoment(DateTime instant) =>
    '${ViennaTime.formatBookingDate(instant)}, ${ViennaTime.formatTime(instant)}';
