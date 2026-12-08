import 'package:intl/intl.dart';

import '../../../app/language.dart';

import '../../../core/models/payment.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/format/formatters.dart';

/// "2,5" for hours: no trailing zeros, German decimal comma.
String formatHours(double hours) => NumberFormat('#,##0.##', AppIntl.intlLocale).format(hours);

extension VoucherText on Voucher {
  /// What the voucher takes off, e.g. "20 % Rabatt", "€ 10,00 Rabatt", "3 Std. gratis".
  String discountLabel(AppLocalizations l10n) => switch (discountType) {
    DiscountType.percentage => l10n.voucherDiscountPercent(discountPercentage ?? 0),
    DiscountType.fixedAmount => l10n.voucherDiscountAmount(formatEuro(discountAmountCents ?? 0)),
    DiscountType.freeHours => l10n.voucherDiscountHours(formatHours(discountHours ?? 0)),
    DiscountType.unknown => name,
  };
}
