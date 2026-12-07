import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../core/models/payment.dart';
import '../../../l10n/app_localizations.dart';

/// Labels as on the web (`payment-status.util.ts`) and a colour per outcome.
extension PaymentStatusText on PaymentStatus {
  String label(AppLocalizations l10n) => switch (this) {
    PaymentStatus.pending => l10n.paymentStatusPending,
    PaymentStatus.requiresPayment => l10n.paymentStatusRequiresPayment,
    PaymentStatus.requiresCardVerification => l10n.paymentStatusRequiresCardVerification,
    PaymentStatus.succeeded => l10n.paymentStatusSucceeded,
    PaymentStatus.failed => l10n.paymentStatusFailed,
    PaymentStatus.free => l10n.paymentStatusFree,
    PaymentStatus.refunded => l10n.paymentStatusRefunded,
    PaymentStatus.partiallyRefunded => l10n.paymentStatusPartiallyRefunded,
    PaymentStatus.cancelled => l10n.paymentStatusCancelled,
    PaymentStatus.unknown => l10n.paymentStatusUnknown,
  };

  Color get color => switch (this) {
    PaymentStatus.succeeded || PaymentStatus.free => BcubeColors.success,
    PaymentStatus.failed => BcubeColors.danger,
    PaymentStatus.pending ||
    PaymentStatus.requiresPayment ||
    PaymentStatus.requiresCardVerification => BcubeColors.warning,
    PaymentStatus.refunded ||
    PaymentStatus.partiallyRefunded ||
    PaymentStatus.cancelled ||
    PaymentStatus.unknown => BcubeColors.textSecondary,
  };
}
