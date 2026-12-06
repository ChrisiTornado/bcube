import { ComponentFixture, TestBed } from '@angular/core/testing';
import { MessageService } from 'primeng/api';
import { of } from 'rxjs';
import { RefundPaymentComponent, refundableCents } from './refund-payment.component';
import { PaymentService } from '@features/payments/payment.service';
import { PaymentResponse } from '@models/responses/payment/payment-response';

describe('RefundPaymentComponent', () => {
  const payment: PaymentResponse = {
    id: 1, bookingId: 9, userId: 2, studioId: 1, hourlyRateCentsSnapshot: 1500, durationHours: 2,
    baseAmountCents: 3000, discountAmountCents: 0, finalAmountCents: 3000, currency: 'eur',
    status: 'PARTIALLY_REFUNDED', clientSecret: null, refundedAmountCents: 1000, studioName: 'Cube',
    bookingDate: '2026-12-10', createdAt: '2026-12-01T10:00:00Z', invoiceNumber: null
  };
  let fixture: ComponentFixture<RefundPaymentComponent>;
  let component: RefundPaymentComponent;
  let service: jasmine.SpyObj<PaymentService>;

  beforeEach(() => {
    service = jasmine.createSpyObj('PaymentService', ['refund']);
    service.refund.and.returnValue(of({ ...payment, status: 'REFUNDED', refundedAmountCents: 3000 }));
    TestBed.configureTestingModule({
      imports: [RefundPaymentComponent],
      providers: [{ provide: PaymentService, useValue: service }, MessageService]
    });
    fixture = TestBed.createComponent(RefundPaymentComponent);
    component = fixture.componentInstance;
    component.payment = payment;
    fixture.detectChanges();
  });

  it('only paid payments have something left to refund', () => {
    expect(refundableCents(payment)).toBe(2000);
    expect(refundableCents({ ...payment, status: 'FREE' })).toBe(0);
    expect(refundableCents({ ...payment, status: 'REFUNDED' })).toBe(0);
  });

  it('the amount is the share of the payment, capped at what is left', () => {
    expect(component.amountFor(50)).toBe(15);
    expect(component.amountFor(100)).toBe(20);
  });

  it('refunds the chosen share and reports the new payment', () => {
    const emitted: PaymentResponse[] = [];
    component.refunded.subscribe(p => emitted.push(p));
    component.open();
    component.percent = 25;
    component.refund();

    expect(service.refund).toHaveBeenCalledWith(9, 25);
    expect(emitted[0].status).toBe('REFUNDED');
    expect(component.visible).toBeFalse();
  });
});
