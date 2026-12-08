import { BookingStatus } from '@models/booking-status.model';

const BOOKING_STATUS_LABELS: Record<string, string> = {
  [BookingStatus.CONFIRMED]: $localize`Bestätigt`,
  [BookingStatus.DONE]: $localize`Abgeschlossen`,
  [BookingStatus.CANCELLED]: $localize`Storniert`,
  [BookingStatus.PENDING]: $localize`Ausstehend`,
  [BookingStatus.FAILED]: $localize`Fehlgeschlagen`
};

export function getBookingStatusLabel(status: string): string {
  return BOOKING_STATUS_LABELS[status] ?? status;
}
