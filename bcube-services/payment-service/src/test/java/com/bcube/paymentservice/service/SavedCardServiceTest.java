package com.bcube.paymentservice.service;

import com.bcube.paymentservice.persistance.entity.Payment;
import com.bcube.paymentservice.persistance.entity.PaymentStatus;
import com.bcube.paymentservice.persistance.entity.StripeCustomer;
import com.bcube.paymentservice.persistance.repository.PaymentRepository;
import com.bcube.paymentservice.persistance.repository.StripeCustomerRepository;
import com.bcube.paymentservice.service.stripe.StripeService;
import com.bcube.security.RequestingUser;
import org.junit.jupiter.api.Test;
import org.springframework.web.server.ResponseStatusException;

import java.util.Optional;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

/** Saved cards: offered only to the payer of an open payment, one Stripe customer per user. */
class SavedCardServiceTest {

    private final StripeCustomerRepository customers = mock(StripeCustomerRepository.class);
    private final PaymentRepository payments = mock(PaymentRepository.class);
    private final StripeService stripe = mock(StripeService.class);
    private final SavedCardService service = new SavedCardService(customers, payments, stripe);

    private static final RequestingUser OWNER = new RequestingUser(2L, false);

    private Payment payment(PaymentStatus status) {
        Payment payment = Payment.builder().id(10L).bookingId(1L).userId(2L).status(status)
                .stripePaymentIntentId("pi_1").build();
        when(payments.findFirstByBookingIdOrderByIdDesc(1L)).thenReturn(Optional.of(payment));
        return payment;
    }

    @Test
    void theFirstPaymentCreatesTheCustomerAndOpensASession() {
        payment(PaymentStatus.REQUIRES_PAYMENT);
        when(customers.findById(2L)).thenReturn(Optional.empty());
        when(stripe.createCustomer(2L)).thenReturn("cus_1");
        when(stripe.attachCustomer("pi_1", "cus_1")).thenReturn(true);
        when(stripe.createCustomerSession("cus_1")).thenReturn("cuss_1");

        SavedCardService.WalletSession session = service.sessionFor(1L, true, OWNER);

        assertThat(session).isEqualTo(new SavedCardService.WalletSession("cus_1", "cuss_1"));
        verify(customers).saveAndFlush(argThat(customer -> customer.getStripeCustomerId().equals("cus_1")));
    }

    @Test
    void aKnownCustomerIsReused() {
        payment(PaymentStatus.REQUIRES_PAYMENT);
        when(customers.findById(2L)).thenReturn(Optional.of(StripeCustomer.builder().userId(2L).stripeCustomerId("cus_9").build()));
        when(stripe.attachCustomer("pi_1", "cus_9")).thenReturn(true);

        // The web gets no form session: it pays with the saved card directly.
        assertThat(service.sessionFor(1L, false, OWNER)).isEqualTo(new SavedCardService.WalletSession("cus_9", null));
        verify(stripe, never()).createCustomer(anyLong());
        verify(stripe, never()).createCustomerSession(anyString());
    }

    @Test
    void noSavedCardsForACardCheckAPaidBookingOrAnAdmin() {
        Payment payment = payment(PaymentStatus.REQUIRES_CARD_VERIFICATION);
        assertThat(service.sessionFor(1L, false, OWNER)).isEqualTo(SavedCardService.WalletSession.NONE);

        payment.setStatus(PaymentStatus.SUCCEEDED);
        assertThat(service.sessionFor(1L, false, OWNER)).isEqualTo(SavedCardService.WalletSession.NONE);

        // An admin looking at the booking must not get the customer's cards.
        payment.setStatus(PaymentStatus.REQUIRES_PAYMENT);
        assertThat(service.sessionFor(1L, false, new RequestingUser(9L, true))).isEqualTo(SavedCardService.WalletSession.NONE);
        verifyNoInteractions(stripe);
    }

    @Test
    void someoneElsesBookingIsRefused() {
        payment(PaymentStatus.REQUIRES_PAYMENT);
        assertThatThrownBy(() -> service.sessionFor(1L, false, new RequestingUser(3L, false)))
                .isInstanceOf(RuntimeException.class);
        verifyNoInteractions(stripe);
    }

    @Test
    void aCardOfAnotherCustomerCannotBeRemoved() {
        when(customers.findById(2L)).thenReturn(Optional.of(StripeCustomer.builder().userId(2L).stripeCustomerId("cus_9").build()));
        when(stripe.detachCard("cus_9", "pm_other")).thenReturn(false);

        assertThatThrownBy(() -> service.remove(2L, "pm_other")).isInstanceOf(ResponseStatusException.class);
    }

    @Test
    void withoutACustomerThereAreNoCards() {
        when(customers.findById(2L)).thenReturn(Optional.empty());
        assertThat(service.list(2L)).isEmpty();
        verifyNoInteractions(stripe);
    }

    @Test
    void deletingTheAccountDeletesTheCustomer() {
        StripeCustomer customer = StripeCustomer.builder().userId(2L).stripeCustomerId("cus_9").build();
        when(customers.findById(2L)).thenReturn(Optional.of(customer));

        service.deleteCustomer(2L);

        verify(stripe).deleteCustomer("cus_9");
        verify(customers).delete(customer);
    }
}
