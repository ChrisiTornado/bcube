import { appLocale } from '@core/i18n/language';
/** Cents as euros in the page's language, e.g. 4500 -> "€ 45,00" (de-AT) or "€45.00" (en-GB). */
export function formatEuro(cents: number): string {
  return new Intl.NumberFormat(appLocale(), { style: 'currency', currency: 'EUR' }).format(cents / 100);
}

/**
 * The price of a range at an hourly rate, rounded to the cent. A preview: booking-service charges
 * the same (rate × minutes), vouchers are applied in the payment step.
 */
export function priceForMinutes(hourlyRateCents: number, minutes: number): number {
  return Math.round((hourlyRateCents * minutes) / 60);
}

/** Duration as "3 Std." or "1 Std. 30 Min.". */
export function formatDuration(minutes: number): string {
  const h = Math.floor(minutes / 60);
  const m = minutes % 60;
  const hours = h ? $localize`${h}:hours: Std.` : '';
  const mins = m ? $localize`${m}:minutes: Min.` : '';
  return [hours, mins].filter(Boolean).join(' ') || $localize`${0}:minutes: Min.`;
}
