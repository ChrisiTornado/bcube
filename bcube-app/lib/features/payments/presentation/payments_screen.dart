import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_messenger.dart';
import '../../../app/theme.dart';
import '../../../core/models/payment.dart';
import '../../../core/network/api_error_text.dart';
import '../../../core/payments/payment_repository.dart';
import '../../../core/time/vienna_time.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/format/formatters.dart';
import '../../../shared/widgets/async_value_view.dart';
import '../../../shared/widgets/bcube_card.dart';
import '../../../shared/widgets/buttons.dart';
import '../../../shared/widgets/headers.dart';
import '../../../shared/widgets/screens.dart';
import '../../../shared/widgets/states.dart';
import '../application/invoice_sharer.dart';
import '../application/payment_providers.dart';
import 'payment_status_text.dart';

/// The signed-in user's payments with status, voucher discount, refunds and invoice download
/// (web: payment history view). Reached from the settings tab.
class PaymentsScreen extends ConsumerWidget {
  const PaymentsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final value = ref.watch(paymentsPageProvider);
    final pageIndex = ref.watch(paymentsPageIndexProvider);

    return DetailPage(
      title: l10n.paymentsTitle,
      child: AsyncValueView(
        value: value,
        loadingMessage: l10n.paymentsLoading,
        onRetry: () => ref.invalidate(paymentsPageProvider),
        data: (page) => RefreshIndicator(
          onRefresh: () => ref.refresh(paymentsPageProvider.future),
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
                onPrevious: () => ref.read(paymentsPageIndexProvider.notifier).goTo(pageIndex - 1),
                onNext: () => ref.read(paymentsPageIndexProvider.notifier).goTo(pageIndex + 1),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class PaymentCard extends ConsumerStatefulWidget {
  const PaymentCard({super.key, required this.payment});

  final Payment payment;

  @override
  ConsumerState<PaymentCard> createState() => _PaymentCardState();
}

class _PaymentCardState extends ConsumerState<PaymentCard> {
  bool _downloading = false;

  Future<void> _shareInvoice(BuildContext buttonContext) async {
    final l10n = AppLocalizations.of(context);
    final box = buttonContext.findRenderObject() as RenderBox?;
    final origin = box == null ? null : box.localToGlobal(Offset.zero) & box.size;
    final payment = widget.payment;
    setState(() => _downloading = true);
    try {
      final pdf = await ref.read(paymentRepositoryProvider).downloadInvoice(payment.id);
      await ref
          .read(invoiceSharerProvider)
          .share(pdf, fileName: invoiceFileName(payment.id, payment.invoiceNumber), origin: origin);
    } on Exception catch (error) {
      showAppMessage(ref, error.describe(l10n));
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final payment = widget.payment;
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
            Builder(
              builder: (buttonContext) => BcubeSecondaryButton(
                label: l10n.paymentsInvoice,
                icon: Icons.ios_share_rounded,
                loading: _downloading,
                onPressed: () => _shareInvoice(buttonContext),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
