package com.bcube.paymentservice.service;

import com.bcube.paymentservice.client.UserClient;
import com.bcube.paymentservice.persistance.entity.Payment;
import com.bcube.paymentservice.persistance.entity.PaymentStatus;
import com.bcube.paymentservice.persistance.repository.PaymentRepository;
import com.bcube.paymentservice.service.stripe.StripeService;
import com.bcube.security.RequestingUser;
import org.junit.jupiter.api.Test;
import org.springframework.web.server.ResponseStatusException;

import java.util.Optional;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyLong;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

class CheckoutServiceTest {

    private final PaymentRepository payments = mock(PaymentRepository.class);
    private final StripeService stripe = mock(StripeService.class);
    private final SavedCardService savedCards = mock(SavedCardService.class);
    private final CheckoutService service = new CheckoutService(payments, stripe, savedCards,
            mock(UserClient.class), "https://bcube.test/");

    private Payment open() {
        Payment payment = Payment.builder().id(1L).bookingId(5L).userId(7L).finalAmountCents(4500).currency("EUR")
                .studioName("Cube").status(PaymentStatus.REQUIRES_PAYMENT).stripePaymentIntentId("pi_old").build();
        when(payments.findFirstForUpdateByBookingIdOrderByIdDesc(5L)).thenReturn(Optional.of(payment));
        return payment;
    }

    @Test
    void theOldIntentIsStoppedBeforeThePageOpens() {
        Payment payment = open();
        when(stripe.cancelPaymentIntent("pi_old")).thenReturn(true);
        when(savedCards.customerFor(7L)).thenReturn("cus_1");
        when(stripe.createPaymentCheckout(eq(4500L), eq("EUR"), eq("Cube"), eq("cus_1"), any(),
                eq("https://bcube.test/payment-return?booking=5&result=success"),
                eq("https://bcube.test/payment-return?booking=5&result=cancel"), eq("de")))
                .thenReturn(new StripeService.CheckoutState("cs_1", "https://stripe/cs_1", "open", "unpaid", null, null));

        assertThat(service.start(5L, "de", new RequestingUser(7L, false))).isEqualTo("https://stripe/cs_1");
        assertThat(payment.getStripeCheckoutSessionId()).isEqualTo("cs_1");
        assertThat(payment.getStripePaymentIntentId()).isNull();
    }

    @Test
    void alreadyPaidOpensNoSecondPayment() {
        open();
        when(stripe.cancelPaymentIntent("pi_old")).thenReturn(false);

        assertThatThrownBy(() -> service.start(5L, "de", new RequestingUser(7L, false)))
                .isInstanceOf(IllegalStateException.class);
        verify(savedCards, never()).customerFor(anyLong());
    }

    @Test
    void nobodyElseEvenAnAdmin() {
        open();
        assertThatThrownBy(() -> service.start(5L, "de", new RequestingUser(9L, true)))
                .isInstanceOf(ResponseStatusException.class);
    }
}
