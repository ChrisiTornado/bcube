import { currentLanguage } from '@core/i18n/language';
import { Component, ElementRef, EventEmitter, Input, OnDestroy, OnInit, Output, ViewChild, ChangeDetectionStrategy, inject } from '@angular/core';
import { loadStripe, Stripe, StripeElements, StripePaymentElement } from '@stripe/stripe-js';
import { firstValueFrom } from 'rxjs';
import { ButtonModule } from 'primeng/button';
import { environment } from '@environments/environment';
import { PaymentService } from '@features/payments/payment.service';
import { AuthService } from '@core/services/auth.service';
import { UserService } from '@features/users/user.service';
import { User } from '@models/user.model';

/** Stripe wants ISO codes; the profile stores the country as typed (German name). */
const COUNTRY_CODES: Record<string, string> = {
  'österreich': 'AT', 'austria': 'AT', 'at': 'AT', 'deutschland': 'DE', 'germany': 'DE', 'de': 'DE',
  'schweiz': 'CH', 'switzerland': 'CH', 'ch': 'CH', 'liechtenstein': 'LI', 'italien': 'IT', 'italy': 'IT',
  'slowenien': 'SI', 'slowakei': 'SK', 'tschechien': 'CZ', 'ungarn': 'HU', 'kroatien': 'HR', 'polen': 'PL',
  'frankreich': 'FR', 'niederlande': 'NL', 'belgien': 'BE', 'luxemburg': 'LU', 'spanien': 'ES'
};

type BillingDetails = {
  name: string;
  email: string;
  phone: string;
  address: { line1: string; line2: string; city: string; postal_code: string; country: string; state: string };
};

/** The account's data as Stripe billing details, or null when the address can't be passed on. */
export function billingDetailsOf(user: User | null): BillingDetails | null {
  const country = COUNTRY_CODES[(user?.country ?? '').trim().toLowerCase()];
  if (!user || !country || !user.street?.trim() || !user.plz?.trim() || !user.city?.trim()) return null;
  return {
    name: [user.firstName, user.lastName].filter(Boolean).join(' ').trim() || user.email,
    email: user.email,
    phone: user.phone ?? '',
    address: { line1: user.street.trim(), line2: '', city: user.city.trim(), postal_code: user.plz.trim(), country, state: '' }
  };
}

/**
 * Stripe's Payment Element: card, Apple Pay and Google Pay (where the browser offers them), and in
 * payment mode the user's saved cards with the option to save this one. The card data goes from
 * Stripe's frame straight to Stripe, never through our page or servers.
 */
@Component({
    selector: 'app-stripe-card',
    imports: [ButtonModule],
    templateUrl: './stripe-card.component.html',
    changeDetection: ChangeDetectionStrategy.Eager,
    styleUrl: './stripe-card.component.css'
})
export class StripeCardComponent implements OnInit, OnDestroy {
  private readonly paymentService = inject(PaymentService);
  private readonly authService = inject(AuthService);
  private readonly userService = inject(UserService);
  /** From the account: Stripe then asks for nothing but the card. */
  private billingDetails: BillingDetails | null = null;

  @Input({ required: true }) clientSecret!: string;
  /** For the saved cards (payment mode only). */
  @Input() bookingId: number | null = null;
  @Input() submitLabel = $localize`Bezahlen`;
  // 'setup' verifies+fingerprints a card via a SetupIntent without charging it - used for
  // requiresCardVerification vouchers (welcome voucher) redeeming to a FREE booking. Never saves it.
  @Input() mode: 'payment' | 'setup' = 'payment';

  @Output() paymentSucceeded = new EventEmitter<void>();
  @Output() paymentFailed = new EventEmitter<string>();

  @ViewChild('cardElement') cardElementRef!: ElementRef<HTMLDivElement>;

  submitting = false;
  ready = false;
  cardError: string | null = null;
  private stripe: Stripe | null = null;
  private elements: StripeElements | null = null;
  private paymentElement: StripePaymentElement | null = null;

  async ngOnInit(): Promise<void> {
    this.stripe = await loadStripe(environment.stripePublishableKey);
    if (!this.stripe) {
      this.cardError = $localize`Zahlungsformular konnte nicht geladen werden.`;
      return;
    }

    this.billingDetails = billingDetailsOf(await this.loadUser());

    // Saved cards are a bonus: without the session the form still takes a new card.
    let customerSessionClientSecret: string | undefined;
    if (this.mode === 'payment' && this.bookingId != null) {
      try {
        customerSessionClientSecret = (await firstValueFrom(this.paymentService.walletSession(this.bookingId)))
          .customerSessionClientSecret ?? undefined;
      } catch {
        customerSessionClientSecret = undefined;
      }
    }

    // Stripe renders into its own iframe, so our dark theme never reaches it: 'night' matches it.
    this.elements = this.stripe.elements({
      clientSecret: this.clientSecret,
      customerSessionClientSecret,
      locale: currentLanguage(),
      appearance: {
        theme: 'night',
        variables: { colorPrimary: '#ffffff', colorDanger: '#f38b8b', borderRadius: '8px' }
      }
    });
    // Name, email, phone and address come from the account (passed on when confirming), so only
    // the card is typed in. Link would ask for an email and phone again: off.
    const known = this.billingDetails != null;
    this.paymentElement = this.elements.create('payment', {
      layout: 'tabs',
      wallets: { link: 'never' },
      fields: {
        billingDetails: known
          ? { name: 'never', email: 'never', phone: 'never', address: 'never' }
          : { address: 'if_required' }
      }
    });
    this.paymentElement.mount(this.cardElementRef.nativeElement);
    this.paymentElement.on('ready', () => this.ready = true);
    this.paymentElement.on('change', event => {
      if (event.complete) this.cardError = null;
    });
  }

  /** The stored session lacks the address; user-service has it. Falls back to Stripe's fields. */
  private async loadUser(): Promise<User | null> {
    const stored = this.authService.getUser();
    if (!stored?.id) return null;
    try {
      return { ...stored, ...(await firstValueFrom(this.userService.getById(stored.id))) };
    } catch {
      return stored;
    }
  }

  ngOnDestroy(): void {
    this.paymentElement?.destroy();
  }

  async confirmPayment(): Promise<void> {
    if (!this.stripe || !this.elements || this.submitting) return;

    this.submitting = true;
    this.cardError = null;

    // Only methods without a redirect are offered (payment-service: allow_redirects=never), so
    // the result comes back here; the return URL is only Stripe's formal requirement.
    const confirmParams = {
      return_url: window.location.href,
      ...(this.billingDetails ? { payment_method_data: { billing_details: this.billingDetails } } : {})
    };
    const result = this.mode === 'setup'
      ? await this.stripe.confirmSetup({ elements: this.elements, confirmParams, redirect: 'if_required' })
      : await this.stripe.confirmPayment({ elements: this.elements, confirmParams, redirect: 'if_required' });

    this.submitting = false;

    if (result.error) {
      this.cardError = result.error.message ?? $localize`Zahlung fehlgeschlagen.`;
      this.paymentFailed.emit(this.cardError);
      return;
    }

    const status = this.mode === 'setup'
      ? (result as { setupIntent?: { status: string } }).setupIntent?.status
      : (result as { paymentIntent?: { status: string } }).paymentIntent?.status;

    if (status === 'succeeded' || status === 'processing') {
      this.paymentSucceeded.emit();
    } else {
      this.cardError = $localize`Zahlung konnte nicht bestätigt werden.`;
      this.paymentFailed.emit(this.cardError);
    }
  }
}
