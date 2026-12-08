import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../core/models/payment.dart';
import '../../../core/time/vienna_time.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/format/formatters.dart';
import '../../../shared/widgets/async_value_view.dart';
import '../../../shared/widgets/bcube_card.dart';
import '../../../shared/widgets/headers.dart';
import '../../../shared/widgets/screens.dart';
import '../../../shared/widgets/states.dart';
import '../application/payment_providers.dart';
import 'invoice_button.dart';
import 'payment_status_text.dart';

/// A user's payments with status, voucher discount, refunds and invoice download (web: payment
/// history view for a customer). Admins open it from the user screen ([userId], [title]);
/// customers find their invoices on the bookings.
class PaymentsScreen extends ConsumerWidget {
  const PaymentsScreen({super.key, this.userId, this.title});

  final int? userId;
  final String? title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final pageProvider = paymentsPageProvider(userId);
    final indexProvider = paymentsPageIndexProvider(userId);
    final value = ref.watch(pageProvider);
    final pageIndex = ref.watch(indexProvider);

    return DetailPage(
      title: title ?? l10n.paymentsTitle,
      child: AsyncValueView(
        value: value,
        loadingMessage: l10n.paymentsLoading,
        onRetry: () => ref.invalidate(pageProvider),
        data: (page) => RefreshIndicator(
          onRefresh: () => ref.refresh(pageProvider.future),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(BcubeSpacing.md, BcubeSpacing.xs, BcubeSpacing.md, BcubeSpacing.xl),
            children: [
              if (page.content.isEmpty)
                EmptyStateCard(title: l10n.paymentsEmptyTitle, message: l10n.paymentsEmptyMessage)
              else
                for (final payment in page.content) ...[
                  PaymentCard(payment: payment),
                  const SizedBox(height: BcubeSpacing.md),
                ],
              PaginationFooter(
                currentPage: pageIndex,
                totalPages: page.totalPages,
                loading: value.isLoading,
                onPrevious: () => ref.read(indexProvider.notifier).goTo(pageIndex - 1),
                onNext: () => ref.read(indexProvider.notifier).goTo(pageIndex + 1),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class PaymentCard extends StatelessWidget {
  const PaymentCard({super.key, required this.payment});

  final Payment payment;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final date = payment.bookingDate;
    final studio = payment.studioName ?? '–';
    final discount = payment.discountAmountCents ?? 0;
    final refunded = payment.refundedAmountCents ?? 0;

    return BcubeCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(studio, style: BcubeTextStyles.headline),
                    if (date != null) Text(ViennaTime.formatDate(date.noon), style: BcubeTextStyles.bodySecondary),
                  ],
                ),
              ),
              const SizedBox(width: BcubeSpacing.sm),
              Text(
                formatEuro(payment.finalAmountCents),
                style: BcubeTextStyles.headline.copyWith(color: BcubeColors.accent),
              ),
            ],
          ),
          const SizedBox(height: BcubeSpacing.sm),
          Wrap(
            spacing: BcubeSpacing.xs,
            runSpacing: BcubeSpacing.xs,
            children: [
              BcubeTag(label: payment.status.label(l10n), icon: Icons.circle, color: payment.status.color),
              if (discount > 0)
                BcubeTag(label: l10n.paymentsDiscount(formatEuro(discount)), icon: Icons.local_offer_rounded),
              if (refunded > 0) BcubeTag(label: l10n.paymentsRefunded(formatEuro(refunded)), icon: Icons.undo_rounded),
            ],
          ),
          if (payment.hasInvoice) ...[
            const SizedBox(height: BcubeSpacing.md),
            InvoiceButton(payment: payment),
            for (final note in payment.creditNotes) ...[
              const SizedBox(height: BcubeSpacing.xs),
              InvoiceButton(payment: payment, creditNote: note),
            ],
          ],
        ],
      ),
    );
  }
}
