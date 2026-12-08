import { Component, ElementRef, EventEmitter, Input, OnDestroy, OnInit, Output, ViewChild, ChangeDetectionStrategy, inject } from '@angular/core';
import { loadStripe, Stripe, StripeElements, StripePaymentElement } from '@stripe/stripe-js';
import { firstValueFrom } from 'rxjs';
import { ButtonModule } from 'primeng/button';
import { environment } from '@environments/environment';
import { PaymentService } from '@features/payments/payment.service';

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

  @Input({ required: true }) clientSecret!: string;
  /** For the saved cards (payment mode only). */
  @Input() bookingId: number | null = null;
  @Input() submitLabel = 'Bezahlen';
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
      this.cardError = 'Zahlungsformular konnte nicht geladen werden.';
      return;
    }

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
      locale: 'de',
      appearance: {
        theme: 'night',
        variables: { colorPrimary: '#ffffff', colorDanger: '#f38b8b', borderRadius: '8px' }
      }
    });
    this.paymentElement = this.elements.create('payment', {
      layout: 'tabs',
      // The address isn't needed for cards in Austria; Stripe asks where a method requires it.
      fields: { billingDetails: { address: 'if_required' } }
    });
    this.paymentElement.mount(this.cardElementRef.nativeElement);
    this.paymentElement.on('ready', () => this.ready = true);
    this.paymentElement.on('change', event => {
      if (event.complete) this.cardError = null;
    });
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
    const confirmParams = { return_url: window.location.href };
    const result = this.mode === 'setup'
      ? await this.stripe.confirmSetup({ elements: this.elements, confirmParams, redirect: 'if_required' })
      : await this.stripe.confirmPayment({ elements: this.elements, confirmParams, redirect: 'if_required' });

    this.submitting = false;

    if (result.error) {
      this.cardError = result.error.message ?? 'Zahlung fehlgeschlagen.';
      this.paymentFailed.emit(this.cardError);
      return;
    }

    const status = this.mode === 'setup'
      ? (result as { setupIntent?: { status: string } }).setupIntent?.status
      : (result as { paymentIntent?: { status: string } }).paymentIntent?.status;

    if (status === 'succeeded' || status === 'processing') {
      this.paymentSucceeded.emit();
    } else {
      this.cardError = 'Zahlung konnte nicht bestätigt werden.';
      this.paymentFailed.emit(this.cardError);
    }
  }
}
