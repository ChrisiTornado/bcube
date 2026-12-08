const EURO = new Intl.NumberFormat('de-AT', { style: 'currency', currency: 'EUR' });

/** Cents as euros, e.g. 4500 -> "€ 45,00" (de-AT). */
export function formatEuro(cents: number): string {
  return EURO.format(cents / 100);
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
  return [h ? `${h} Std.` : '', m ? `${m} Min.` : ''].filter(Boolean).join(' ') || '0 Min.';
}
