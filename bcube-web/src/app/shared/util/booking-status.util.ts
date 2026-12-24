import { BookingStatus } from '@models/booking-status.model';

const BOOKING_STATUS_LABELS: Record<string, string> = {
  [BookingStatus.CONFIRMED]: $localize`Bestätigt`,
  [BookingStatus.DONE]: $localize`Abgeschlossen`,
  [BookingStatus.CANCELLED]: $localize`Storniert`,
  [BookingStatus.PENDING]: $localize`Ausstehend`,
  [BookingStatus.FAILED]: $localize`Fehlgeschlagen`
};

type Visit = { checkedInAt?: string | null; checkedOutAt?: string | null };

/** Checked in and not yet out: someone is in the cube. */
export function isActiveVisit(status: string, visit?: Visit | null): boolean {
  return status === BookingStatus.CONFIRMED && !!visit?.checkedInAt && !visit.checkedOutAt;
}

/** With the booking's check-in times, a running visit reads "Aktiv". */
export function getBookingStatusLabel(status: string,
    visit?: Visit | null): string {
  if (isActiveVisit(status, visit)) return $localize`Aktiv`;
  return BOOKING_STATUS_LABELS[status] ?? status;
}
