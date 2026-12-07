import { TEST_BOOKING_RULES } from '@core/services/rules.service.testing';
import { BookingStatus } from '@models/booking-status.model';
import { VisitBooking, checkInOpensAt, visitStage } from '@shared/util/booking-visit.util';

describe('visitStage', () => {
  const start = new Date('2026-12-10T11:00:00Z');
  const end = new Date('2026-12-10T13:00:00Z');
  const booking = (over: Partial<VisitBooking> = {}): VisitBooking => ({
    status: BookingStatus.CONFIRMED,
    startTime: start.toISOString(),
    endTime: end.toISOString(),
    checkedInAt: null,
    checkedOutAt: null,
    ...over
  });
  const at = (b: VisitBooking, minutesFromStart: number) =>
    visitStage(b, TEST_BOOKING_RULES, new Date(start.getTime() + minutesFromStart * 60_000));

  it('opens the check-in 15 minutes before the start and closes it at the end', () => {
    expect(at(booking(), -16)).toBe('upcoming');
    expect(at(booking(), -15)).toBe('checkIn');
    expect(at(booking(), 119)).toBe('checkIn');
    expect(at(booking(), 120)).toBe('none');
    expect(checkInOpensAt(booking(), TEST_BOOKING_RULES)).toEqual(new Date('2026-12-10T10:45:00Z'));
  });

  it('allows the check-out until an hour after the end', () => {
    const checkedIn = booking({ checkedInAt: start.toISOString() });
    expect(at(checkedIn, 0)).toBe('inSession');
    expect(at({ ...checkedIn, status: BookingStatus.DONE }, 179)).toBe('inSession');
    expect(at(checkedIn, 181)).toBe('finished');
    expect(at({ ...checkedIn, checkedOutAt: start.toISOString() }, 10)).toBe('finished');
  });

  it('has nothing to do for pending or cancelled bookings', () => {
    expect(at(booking({ status: BookingStatus.PENDING }), 0)).toBe('none');
    expect(at(booking({ status: BookingStatus.CANCELLED }), 0)).toBe('none');
  });

  it('prefers the backend\'s checkInOpensAt', () => {
    const b = booking({ checkInOpensAt: '2026-12-10T10:30:00Z' });
    expect(at(b, -20)).toBe('checkIn');
  });
});
