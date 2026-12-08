import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_messenger.dart';
import '../../../app/theme.dart';
import '../../../core/models/payment.dart';
import '../../../core/network/api_error_text.dart';
import '../../../core/payments/payment_repository.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/async_value_view.dart';
import '../../../shared/widgets/bcube_card.dart';
import '../../../shared/widgets/dialogs.dart';
import '../../../shared/widgets/screens.dart';

final savedCardsProvider = FutureProvider.autoDispose<List<SavedCard>>(
  (ref) => ref.watch(paymentRepositoryProvider).getSavedCards(),
);

/// The cards saved at Stripe when paying; removable here (web: profile, "Zahlungsmethoden").
class PaymentMethodsScreen extends ConsumerWidget {
  const PaymentMethodsScreen({super.key});

  Future<void> _remove(BuildContext context, WidgetRef ref, SavedCard card) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showConfirmDialog(
      context,
      title: l10n.paymentMethodsRemoveTitle,
      message: l10n.paymentMethodsRemoveMessage(card.label),
      confirmLabel: l10n.paymentMethodsRemove,
      destructive: true,
    );
    if (!confirmed) return;
    try {
      await ref.read(paymentRepositoryProvider).removeSavedCard(card.id);
      ref.invalidate(savedCardsProvider);
    } on Exception catch (error) {
      showAppMessage(ref, error.describe(l10n));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return DetailPage(
      title: l10n.settingsPaymentMethods,
      child: AsyncValueView(
        value: ref.watch(savedCardsProvider),
        loadingMessage: l10n.paymentMethodsLoading,
        onRetry: () => ref.invalidate(savedCardsProvider),
        data: (cards) => ListView(
          padding: const EdgeInsets.fromLTRB(BcubeSpacing.md, BcubeSpacing.xs, BcubeSpacing.md, BcubeSpacing.xl),
          children: [
            if (cards.isEmpty)
              Text(l10n.paymentMethodsEmpty, style: BcubeTextStyles.bodySecondary, textAlign: TextAlign.center)
            else
              BcubeCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (final card in cards)
                      ListTile(
                        leading: const Icon(Icons.credit_card_rounded, color: BcubeColors.accent),
                        title: Text(card.label, style: BcubeTextStyles.body),
                        subtitle: Text(
                          [
                            l10n.paymentMethodsValidUntil(card.expiry),
                            if (card.wallet == 'apple_pay') 'Apple Pay',
                            if (card.wallet == 'google_pay') 'Google Pay',
                          ].join(' · '),
                          style: BcubeTextStyles.caption,
                        ),
                        trailing: IconButton(
                          tooltip: l10n.paymentMethodsRemove,
                          icon: const Icon(Icons.delete_outline_rounded, color: BcubeColors.danger),
                          onPressed: () => _remove(context, ref, card),
                        ),
                      ),
                  ],
                ),
              ),
            const SizedBox(height: BcubeSpacing.md),
            Text(l10n.paymentMethodsHint, style: BcubeTextStyles.caption),
          ],
        ),
      ),
    );
  }
}
