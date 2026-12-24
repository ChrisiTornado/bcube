import { Provider } from '@angular/core';
import { BookingRules, RulesService, StudioRules } from '@core/services/rules.service';

/** The backend's default rules (booking-service / studio-service application.properties). */
export const TEST_BOOKING_RULES: BookingRules = {
  slotMinutes: 15,
  defaultStart: '12:00',
  defaultEnd: '15:00',
  bookingHorizonMonths: 12,
  fullRefundHoursBefore: 24,
  lateRefundPercent: 50,
  noRefundHoursBefore: 12,
  checkInOpensMinutesBefore: 15,
  checkOutGraceMinutes: 60,
  incidentMaxImages: 3,
  reminderMinutesBeforeStart: 60,
  reminderMinutesBeforeEnd: [30, 15, 5],
  bookingLeadMinutes: 60,
  paymentHoldMinutes: 15,
  breakMinutes: 15
};

export const TEST_STUDIO_RULES: StudioRules = {
  imageCount: 5,
  maxEquipment: 60,
  maxCapacity: 30,
  maxSizeSqm: 500,
  maxTextLength: 2000,
  equipmentCategories: [
    { key: 'MICROPHONE', label: 'Mikrofone' },
    { key: 'INTERFACE', label: 'Interfaces & Wandler' },
    { key: 'MONITORING', label: 'Abhöre' },
    { key: 'HEADPHONES', label: 'Kopfhörer' },
    { key: 'INSTRUMENT', label: 'Instrumente' },
    { key: 'OUTBOARD', label: 'Outboard & Effekte' },
    { key: 'SOFTWARE', label: 'Software' },
    { key: 'ROOM', label: 'Raum & Akustik' },
    { key: 'OTHER', label: 'Sonstiges' }
  ]
};

/** A RulesService with the rules already loaded (no HTTP). */
export function provideTestRules(booking: BookingRules | null = TEST_BOOKING_RULES, studio: StudioRules | null = TEST_STUDIO_RULES): Provider {
  const service = Object.create(RulesService.prototype) as RulesService;
  service.booking = booking;
  service.studio = studio;
  return { provide: RulesService, useValue: service };
}
