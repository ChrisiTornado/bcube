import { BookingRules } from '@core/services/rules.service';
import { BookingStatus } from '@models/booking-status.model';

/**
 * Where a customer is with a booking's check-in and check-out; same rules as booking-service's
 * BookingVisitService and the app's booking_visit.dart (the backend checks them again).
 * - none: nothing to do (not confirmed, or over without a check-in)
 * - upcoming: confirmed, check-in not open yet
 * - checkIn: check-in open (from checkInOpensMinutesBefore before the start until the end)
 * - inSession: checked in, check-out possible until checkOutGraceMinutes after the end
 * - finished: checked out, or past the check-out window
 */
export type VisitStage = 'none' | 'upcoming' | 'checkIn' | 'inSession' | 'finished';

export interface VisitBooking {
  status: BookingStatus | string;
  startTime: string;
  endTime: string;
  checkedInAt: string | null;
  checkedOutAt: string | null;
  checkInOpensAt?: string | null;
}

export function checkInOpensAt(booking: VisitBooking, rules: BookingRules): Date {
  if (booking.checkInOpensAt) return new Date(booking.checkInOpensAt);
  return new Date(new Date(booking.startTime).getTime() - rules.checkInOpensMinutesBefore * 60_000);
}

export function visitStage(booking: VisitBooking, rules: BookingRules, now: Date = new Date()): VisitStage {
  const end = new Date(booking.endTime).getTime();
  if (booking.checkedInAt) {
    const closes = end + rules.checkOutGraceMinutes * 60_000;
    if (booking.checkedOutAt || now.getTime() > closes) return 'finished';
    return booking.status === BookingStatus.CONFIRMED || booking.status === BookingStatus.DONE ? 'inSession' : 'finished';
  }
  if (booking.status !== BookingStatus.CONFIRMED || now.getTime() >= end) return 'none';
  return now < checkInOpensAt(booking, rules) ? 'upcoming' : 'checkIn';
}
