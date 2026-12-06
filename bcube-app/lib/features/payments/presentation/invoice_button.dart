import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_messenger.dart';
import '../../../core/models/payment.dart';
import '../../../core/network/api_error_text.dart';
import '../../../core/payments/payment_repository.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/buttons.dart';
import '../application/invoice_sharer.dart';

/// Downloads the invoice of [payment] and hands it to the share sheet (save, mail, print).
/// Only for payments with [Payment.hasInvoice].
class InvoiceButton extends ConsumerStatefulWidget {
  const InvoiceButton({super.key, required this.payment});

  final Payment payment;

  @override
  ConsumerState<InvoiceButton> createState() => _InvoiceButtonState();
}

class _InvoiceButtonState extends ConsumerState<InvoiceButton> {
  bool _downloading = false;

  Future<void> _share() async {
    final l10n = AppLocalizations.of(context);
    // Where the share sheet points to on iPad.
    final box = context.findRenderObject() as RenderBox?;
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
  Widget build(BuildContext context) => BcubeSecondaryButton(
    label: AppLocalizations.of(context).paymentsInvoice,
    icon: Icons.ios_share_rounded,
    loading: _downloading,
    onPressed: _share,
  );
}
