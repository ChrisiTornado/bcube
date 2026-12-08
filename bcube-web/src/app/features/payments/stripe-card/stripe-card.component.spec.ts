import { of } from 'rxjs';
import { PaymentService } from '@features/payments/payment.service';
import { ComponentFixture, TestBed } from '@angular/core/testing';
import { StripeCardComponent, billingDetailsOf } from './stripe-card.component';
import { AuthService } from '@core/services/auth.service';
import { UserService } from '@features/users/user.service';
import { User } from '@models/user.model';

describe('StripeCardComponent', () => {
  let component: StripeCardComponent;
  let fixture: ComponentFixture<StripeCardComponent>;

  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [StripeCardComponent],
      providers: [
        { provide: PaymentService, useValue: { walletSession: () => of({ customerId: null, customerSessionClientSecret: null }) } },
        { provide: AuthService, useValue: { getUser: () => null } },
        { provide: UserService, useValue: { getById: () => of(null) } }
      ]
    }).compileComponents();

    fixture = TestBed.createComponent(StripeCardComponent);
    component = fixture.componentInstance;
    component.clientSecret = 'pi_test_secret';
    fixture.detectChanges();
  });

  it('creates', () => {
    expect(component).toBeTruthy();
  });

  it('does not attempt to confirm payment while a previous confirmation is still in flight', async () => {
    component.submitting = true;
    await component.confirmPayment();
    expect(component.submitting).toBeTrue();
  });
});

describe('billingDetailsOf', () => {
  const user: User = {
    id: 1, email: 'lena@example.com', role: 'USER', firstName: 'Lena', lastName: 'Beispiel', phone: '+43660',
    street: 'Hauptstraße 1', plz: '1100', city: 'Wien', country: 'Österreich'
  };

  it('passes the account on, the country as ISO code, so Stripe asks only for the card', () => {
    expect(billingDetailsOf(user)).toEqual({
      name: 'Lena Beispiel', email: 'lena@example.com', phone: '+43660',
      address: { line1: 'Hauptstraße 1', line2: '', city: 'Wien', postal_code: '1100', country: 'AT', state: '' }
    });
  });

  it('without an address or with an unknown country Stripe asks itself', () => {
    expect(billingDetailsOf({ ...user, street: undefined })).toBeNull();
    expect(billingDetailsOf({ ...user, country: 'Atlantis' })).toBeNull();
    expect(billingDetailsOf(null)).toBeNull();
  });
});
