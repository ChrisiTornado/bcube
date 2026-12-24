import { SimpleChange } from '@angular/core';
import { of } from 'rxjs';
import { BookingPaymentStepComponent } from './booking-payment-step.component';
import { BookingService } from '@features/bookings/booking.service';
import { PaymentService } from '@features/payments/payment.service';
import { Studio } from '@models/studio.model';
import { TestBed } from '@angular/core/testing';
import { provideTestRules } from '@core/services/rules.service.testing';

describe('BookingPaymentStepComponent', () => {
  let component: BookingPaymentStepComponent;

  beforeEach(() => {
    TestBed.configureTestingModule({ providers: [provideTestRules()] });
    component = TestBed.runInInjectionContext(() => new BookingPaymentStepComponent({} as BookingService, {
      // A saved card, so the card step stays on the page.
      getSavedCards: () => of([{ id: 'pm_1', brand: 'visa', last4: '4242' }]),
      checkoutUrl: () => of('https://checkout.stripe.test/s')
    } as unknown as PaymentService));
    component.studio = { hourlyRateCents: 1500 } as Studio;
    component.times = {
      startTime: new Date('2026-09-01T10:00:00'),
      endTime: new Date('2026-09-01T11:30:00')
    };
    component.userId = 1;
  });

  it('creates', () => {
    expect(component).toBeTruthy();
  });

  it('computes duration in hours from the selected times', () => {
    expect(component.durationHours).toBe(1.5);
  });

  it('computes the amount owed from the studio rate and duration', () => {
    expect(component.amountCents).toBe(2250);
  });

  it('formats cents as a EUR currency string', () => {
    expect(component.formatAmount(2250)).toContain('22,50');
  });

  it('switches to the card step once a booking with a clientSecret arrives', () => {
    expect(component.state).toBe('confirm');

    component.booking = {
      id: 1,
      clientSecret: 'pi_test_secret',
      amountDueCents: 2250
    } as any;
    component.ngOnChanges({ booking: {} as any });

    expect(component.state).toBe('card');
  });

  it('applies a voucher discount to the displayed amount', () => {
    component.voucherPreview = { code: 'TEST', discountAmountCents: 500, baseAmountCents: 2250, finalAmountCents: 1750 };
    expect(component.amountCents).toBe(1750);
  });

  it('emits the applied voucher code (not the raw input) on confirm', () => {
    let emitted: string | undefined = 'unset';
    component.confirmClicked.subscribe(code => emitted = code);

    component.voucherCode = 'TEST';
    component.confirmBooking();
    expect(emitted).toBeUndefined();

    component.voucherPreview = { code: 'TEST', discountAmountCents: 500, baseAmountCents: 2250, finalAmountCents: 1750 };
    component.confirmBooking();
    expect(emitted).toBe('TEST');
  });

  it('cannot go on to the payment without chosen times', () => {
    component.times = null;
    let emitted = false;
    component.confirmClicked.subscribe(() => emitted = true);
    component.confirmBooking();
    expect(emitted).toBeFalse();
    expect(component.durationHours).toBe(0);
  });

  it('back to the first step when the booking was withdrawn', () => {
    component.booking = { id: 1, clientSecret: 'cs', amountDueCents: 2250 } as never;
    component.ngOnChanges({ booking: new SimpleChange(null, component.booking, false) });
    expect(component.state).toBe('card');
    component.booking = null;
    component.ngOnChanges({ booking: new SimpleChange({}, null, false) });
    expect(component.state).toBe('confirm');
  });

  it('after the card it asks payment-service to check at Stripe before reading the booking', () => {
    const calls: string[] = [];
    const payments = { syncWithStripe: () => { calls.push('sync'); return of(undefined); } } as unknown as PaymentService;
    const bookings = { getBookingById: () => { calls.push('read'); return of({ status: 'CONFIRMED' }); } } as unknown as BookingService;
    const step = TestBed.runInInjectionContext(() => new BookingPaymentStepComponent(bookings, payments));
    step.booking = { id: 4, clientSecret: 'cs', amountDueCents: 2250 } as never;
    let confirmed = 0;
    step.paymentConfirmed.subscribe(id => confirmed = id);

    step.onPaid();

    expect(calls).toEqual(['sync', 'read']);
    expect(confirmed).toBe(4);
  });

  it('knows how long the time is held for the note in the card step', () => {
    expect(component.holdMinutes).toBe(15);
  });

  it('without a saved card it goes straight to the payment page', () => {
    const left: string[] = [];
    const payments = {
      getSavedCards: () => of([]),
      checkoutUrl: (id: number) => of(`https://checkout.stripe.test/${id}`)
    } as unknown as PaymentService;
    const step = TestBed.runInInjectionContext(() => new BookingPaymentStepComponent({} as BookingService, payments));
    step['leaveTo'] = (url: string) => left.push(url);
    step.booking = { id: 9, clientSecret: 'cs', amountDueCents: 2250 } as never;

    step.ngOnChanges({ booking: new SimpleChange(null, step.booking, false) });

    expect(left).toEqual(['https://checkout.stripe.test/9']);
  });

  it('with a saved card it offers it and stays', () => {
    let left = false;
    component['leaveTo'] = () => { left = true; };
    component.booking = { id: 1, clientSecret: 'cs', amountDueCents: 2250 } as never;

    component.ngOnChanges({ booking: new SimpleChange(null, component.booking, false) });

    expect(component.savedCards.map(card => component.cardLabel(card))).toEqual(['Visa •••• 4242']);
    expect(left).toBeFalse();
  });
});
