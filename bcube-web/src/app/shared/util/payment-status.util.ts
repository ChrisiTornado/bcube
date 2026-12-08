import { PaymentStatus } from '@models/responses/payment/payment-response';

const PAYMENT_STATUS_LABELS: Record<string, string> = {
  PENDING: $localize`Ausstehend`,
  REQUIRES_PAYMENT: $localize`Zahlung ausstehend`,
  REQUIRES_CARD_VERIFICATION: $localize`Kartenprüfung ausstehend`,
  SUCCEEDED: $localize`Bezahlt`,
  FAILED: $localize`Fehlgeschlagen`,
  FREE: $localize`Kostenlos`,
  REFUNDED: $localize`Erstattet`,
  PARTIALLY_REFUNDED: $localize`Teilweise erstattet`,
  CANCELLED: $localize`Abgebrochen`
};

export function getPaymentStatusLabel(status: PaymentStatus | string): string {
  return PAYMENT_STATUS_LABELS[status] ?? status;
}
