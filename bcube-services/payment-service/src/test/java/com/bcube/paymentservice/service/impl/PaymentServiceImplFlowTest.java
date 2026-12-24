package com.bcube.paymentservice.service.impl;

import com.bcube.paymentservice.persistance.repository.PaymentRefundRepository;

import com.bcube.paymentservice.client.BookingClient;
import com.bcube.paymentservice.client.NotificationClient;
import com.bcube.paymentservice.client.UserClient;
import com.bcube.paymentservice.persistance.entity.Payment;
import com.bcube.paymentservice.persistance.entity.PaymentStatus;
import com.bcube.paymentservice.persistance.entity.RedemptionStatus;
import com.bcube.paymentservice.persistance.entity.VoucherRedemption;
import com.bcube.paymentservice.persistance.repository.PaymentRepository;
import com.bcube.paymentservice.persistance.repository.VoucherRedemptionRepository;
import com.bcube.paymentservice.service.invoice.InvoicePdfService;
import com.bcube.paymentservice.service.stripe.StripeService;
import com.bcube.paymentservice.service.voucher.VoucherService;
import com.bcube.security.RequestingUser;
import com.stripe.model.Event;
import com.stripe.model.Refund;
import org.junit.jupiter.api.Test;
import tools.jackson.databind.ObjectMapper;
import tools.jackson.databind.json.JsonMapper;

import java.util.Optional;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

/** The payment flows around a booking: declined cards, late payments, cancelled holds, card checks. */
class PaymentServiceImplFlowTest {

    private final PaymentRepository paymentRepository = mock(PaymentRepository.class);
    private final StripeService stripeService = mock(StripeService.class);
    private final BookingClient bookingClient = mock(BookingClient.class);
    private final NotificationClient notificationClient = mock(NotificationClient.class);
    private final VoucherService voucherService = mock(VoucherService.class);
    private final VoucherRedemptionRepository redemptionRepository = mock(VoucherRedemptionRepository.class);
    private final ObjectMapper objectMapper = JsonMapper.builder().build();

    private final PaymentRefundRepository refundRepository = mock(PaymentRefundRepository.class);

    private final UserClient userClient = mock(UserClient.class);
    private final InvoicePdfService invoicePdfService = mock(InvoicePdfService.class);

    private final PaymentServiceImpl service = new PaymentServiceImpl(
            paymentRepository, stripeService, bookingClient, notificationClient,
            userClient, invoicePdfService, voucherService,
            redemptionRepository, objectMapper, refundRepository
    );

    private static final String PAYLOAD = "{\"data\":{\"object\":{\"id\":\"pi_1\"}}}";
    private static final RequestingUser OWNER = new RequestingUser(2L, false);

    private Payment payment(PaymentStatus status) {
        Payment payment = Payment.builder()
                .id(10L).bookingId(1L).userId(2L).voucherId(5L)
                .status(status).finalAmountCents(4000)
                .stripePaymentIntentId("pi_1").stripeSetupIntentId("seti_1")
                .build();
        when(paymentRepository.findForUpdateByStripePaymentIntentId("pi_1")).thenReturn(Optional.of(payment));
        when(paymentRepository.findFirstForUpdateByBookingIdOrderByIdDesc(1L)).thenReturn(Optional.of(payment));
        when(paymentRepository.findFirstByBookingIdOrderByIdDesc(1L)).thenReturn(Optional.of(payment));
        when(paymentRepository.save(any())).thenAnswer(call -> call.getArgument(0));
        Refund refund = new Refund();
        refund.setId("re_1");
        when(stripeService.createRefund(anyString(), anyLong(), anyString())).thenReturn(refund);
        return payment;
    }

    private VoucherRedemption redemption() {
        VoucherRedemption redemption = VoucherRedemption.builder().id(7L).voucherId(5L).userId(2L)
                .status(RedemptionStatus.REDEEMED).build();
        when(redemptionRepository.findFirstByPaymentIdOrderByIdDesc(10L)).thenReturn(Optional.of(redemption));
        return redemption;
    }

    private void webhook(String type) {
        Event event = new Event();
        event.setType(type);
        when(stripeService.constructWebhookEvent(PAYLOAD, "sig")).thenReturn(event);
        service.handleWebhookEvent(PAYLOAD, "sig");
    }

    @Test
    void aDeclinedCardChangesNothingSoAnotherCardCanStillPay() {
        Payment payment = payment(PaymentStatus.REQUIRES_PAYMENT);

        webhook("payment_intent.payment_failed");
        assertThat(payment.getStatus()).isEqualTo(PaymentStatus.REQUIRES_PAYMENT);
        verifyNoInteractions(bookingClient);

        when(bookingClient.updatePaymentStatus(1L, "SUCCEEDED")).thenReturn(true);
        webhook("payment_intent.succeeded");
        assertThat(payment.getStatus()).isEqualTo(PaymentStatus.SUCCEEDED);
        // No invoice yet: it follows after the check-out.
        assertThat(payment.getInvoiceNumber()).isNull();
        service.issueInvoice(1L);
        assertThat(payment.getInvoiceNumber()).isNotNull();
        verify(stripeService, never()).createRefund(anyString(), anyLong(), anyString());
    }

    @Test
    void aPaymentTheBookingNoLongerWaitsForIsRefundedInFull() {
        Payment payment = payment(PaymentStatus.REQUIRES_PAYMENT);
        VoucherRedemption redemption = redemption();
        when(bookingClient.updatePaymentStatus(1L, "SUCCEEDED")).thenReturn(false);

        webhook("payment_intent.succeeded");

        verify(stripeService).createRefund("pi_1", 4000, "refund-unconfirmed-10");
        assertThat(payment.getStatus()).isEqualTo(PaymentStatus.REFUNDED);
        assertThat(payment.getRefundedAmountCents()).isEqualTo(4000);
        verify(voucherService).release(redemption);
        verify(notificationClient, never()).sendPaymentSucceeded(any(), any(), any(), any(), any(), any());
    }

    @Test
    void withoutAWebhookThePageStillConfirmsAPaidBookingByAskingStripe() {
        Payment payment = payment(PaymentStatus.REQUIRES_PAYMENT);
        when(bookingClient.updatePaymentStatus(1L, "SUCCEEDED")).thenReturn(true);
        when(stripeService.paymentIntentStatus("pi_1")).thenReturn("succeeded");

        service.syncWithStripe(1L, OWNER);

        assertThat(payment.getStatus()).isEqualTo(PaymentStatus.SUCCEEDED);
        verify(bookingClient).updatePaymentStatus(1L, "SUCCEEDED");
    }

    @Test
    void anUnpaidIntentStaysOpenAndAConfirmedOneIsNotAskedAgain() {
        Payment payment = payment(PaymentStatus.REQUIRES_PAYMENT);
        when(stripeService.paymentIntentStatus("pi_1")).thenReturn("requires_payment_method");
        service.syncWithStripe(1L, OWNER);
        assertThat(payment.getStatus()).isEqualTo(PaymentStatus.REQUIRES_PAYMENT);
        verifyNoInteractions(bookingClient);

        payment.setStatus(PaymentStatus.SUCCEEDED);
        service.syncWithStripe(1L, OWNER);
        verify(stripeService).paymentIntentStatus("pi_1");
    }

    @Test
    void onlyTheOwnerMaySync() {
        payment(PaymentStatus.REQUIRES_PAYMENT);
        org.assertj.core.api.Assertions.assertThatThrownBy(() -> service.syncWithStripe(1L, new RequestingUser(99L, false)))
                .isInstanceOf(RuntimeException.class);
        verify(stripeService, never()).paymentIntentStatus(anyString());
    }

    @Test
    void aRedeliveredSuccessIsNotProcessedTwice() {
        payment(PaymentStatus.SUCCEEDED);

        webhook("payment_intent.succeeded");

        verifyNoInteractions(bookingClient);
    }

    @Test
    void cancellingAnUnpaidBookingStopsThePaymentAndGivesTheVoucherBack() {
        Payment payment = payment(PaymentStatus.REQUIRES_PAYMENT);
        VoucherRedemption redemption = redemption();
        when(stripeService.cancelPaymentIntent("pi_1")).thenReturn(true);

        service.cancel(1L);

        assertThat(payment.getStatus()).isEqualTo(PaymentStatus.CANCELLED);
        verify(voucherService).release(redemption);
    }

    @Test
    void aPaymentAlreadyGoingThroughIsLeftToTheWebhook() {
        Payment payment = payment(PaymentStatus.REQUIRES_PAYMENT);
        when(stripeService.cancelPaymentIntent("pi_1")).thenReturn(false);

        service.cancel(1L);

        assertThat(payment.getStatus()).isEqualTo(PaymentStatus.REQUIRES_PAYMENT);
        verifyNoInteractions(voucherService);
    }

    @Test
    void aCardUsedBeforeForTheVoucherFailsTheBookingAndGivesTheVoucherBack() {
        Payment payment = payment(PaymentStatus.REQUIRES_CARD_VERIFICATION);
        VoucherRedemption redemption = redemption();
        when(stripeService.getSetupIntentCardFingerprint("seti_1")).thenReturn("fp");
        when(redemptionRepository.existsByVoucherIdAndCardFingerprint(5L, "fp")).thenReturn(true);

        assertThatThrownBy(() -> service.confirmCardVerification(1L, OWNER))
                .hasMessage("Diese Karte wurde für diesen Gutschein bereits verwendet");

        assertThat(payment.getStatus()).isEqualTo(PaymentStatus.FAILED);
        verify(voucherService).release(redemption);
        verify(bookingClient).updatePaymentStatus(1L, "FAILED");
    }

    @Test
    void aCardCheckAfterTheHoldRanOutDoesNotUseTheVoucher() {
        Payment payment = payment(PaymentStatus.REQUIRES_CARD_VERIFICATION);
        VoucherRedemption redemption = redemption();
        when(stripeService.getSetupIntentCardFingerprint("seti_1")).thenReturn("fp");
        when(bookingClient.updatePaymentStatus(1L, "SUCCEEDED")).thenReturn(false);

        assertThatThrownBy(() -> service.confirmCardVerification(1L, OWNER))
                .hasMessage("Die Reservierung ist abgelaufen. Bitte buche erneut.");

        assertThat(payment.getStatus()).isEqualTo(PaymentStatus.CANCELLED);
        verify(voucherService).release(redemption);
    }

    @Test
    void theInvoiceKeepsTheBuyerAsOfItsIssueEvenAfterTheAccountIsGone() {
        Payment payment = payment(PaymentStatus.REQUIRES_PAYMENT);
        when(paymentRepository.findById(10L)).thenReturn(Optional.of(payment));
        when(userClient.findUser(2L)).thenReturn(new com.bcube.paymentservice.client.UserDto(2L, "max@bcube.at", null, "Max", "Muster"));
        when(bookingClient.updatePaymentStatus(1L, "SUCCEEDED")).thenReturn(true);
        webhook("payment_intent.succeeded");
        service.issueInvoice(1L);

        when(userClient.findUser(2L)).thenReturn(null); // account deleted since
        service.generateInvoicePdf(10L, OWNER, "jwt");

        var buyer = org.mockito.ArgumentCaptor.forClass(com.bcube.paymentservice.client.UserDto.class);
        verify(invoicePdfService, atLeastOnce()).generate(eq(payment), buyer.capture()); // the receipt mail made one too
        assertThat(buyer.getValue().getFirstName()).isEqualTo("Max");
        assertThat(buyer.getValue().getEmail()).isEqualTo("max@bcube.at");
    }

    @Test
    void theAddressAsOfThePaymentIsOnTheInvoiceEvenIfChangedLater() {
        Payment payment = payment(PaymentStatus.REQUIRES_PAYMENT);
        when(paymentRepository.findById(10L)).thenReturn(Optional.of(payment));
        when(userClient.findUser(2L)).thenReturn(new com.bcube.paymentservice.client.UserDto(2L, "max@bcube.at", null, "Max", "Muster",
                "Hauptstraße 1", "1100", "Wien", "Österreich"));
        when(bookingClient.updatePaymentStatus(1L, "SUCCEEDED")).thenReturn(true);
        webhook("payment_intent.succeeded");
        service.issueInvoice(1L);

        // Moved since: the invoice keeps the address it was issued to.
        when(userClient.findUser(2L)).thenReturn(new com.bcube.paymentservice.client.UserDto(2L, "max@bcube.at", null, "Max", "Muster",
                "Neugasse 9", "8010", "Graz", "Österreich"));
        service.generateInvoicePdf(10L, OWNER, "jwt");

        var buyer = org.mockito.ArgumentCaptor.forClass(com.bcube.paymentservice.client.UserDto.class);
        verify(invoicePdfService, atLeastOnce()).generate(eq(payment), buyer.capture()); // the receipt mail made one too
        assertThat(buyer.getValue().getStreet()).isEqualTo("Hauptstraße 1");
        assertThat(buyer.getValue().getCity()).isEqualTo("Wien");
    }

    @Test
    void anOlderInvoiceWithoutBuyerGetsItOnceOnTheFirstDownload() {
        Payment payment = payment(PaymentStatus.SUCCEEDED);
        payment.setInvoiceNumber("RE-2026-000010");
        when(paymentRepository.findById(10L)).thenReturn(Optional.of(payment));
        when(userClient.findUser(2L)).thenReturn(new com.bcube.paymentservice.client.UserDto(2L, "max@bcube.at", null, "Max", "Muster"));

        service.generateInvoicePdf(10L, OWNER, "jwt");
        service.generateInvoicePdf(10L, OWNER, "jwt");

        assertThat(payment.getBuyerLastName()).isEqualTo("Muster");
        verify(userClient, times(1)).findUser(2L);
    }

    @Test
    void beforeAnAccountIsDeletedTheInvoicesKeepTheBuyer() {
        Payment billed = payment(PaymentStatus.SUCCEEDED);
        billed.setInvoiceNumber("BC-2027-0001");
        Payment unbilled = Payment.builder().id(11L).userId(2L).status(PaymentStatus.CANCELLED).build();
        when(paymentRepository.findAllByUserIdOrderByCreatedAtAsc(2L)).thenReturn(java.util.List.of(billed, unbilled));
        when(userClient.findUser(2L)).thenReturn(new com.bcube.paymentservice.client.UserDto(
                2L, "anna@example.com", null, "Anna", "Muster", "Gasse 1", "1100", "Wien", "Österreich"));

        service.keepBuyerForInvoices(2L);

        org.assertj.core.api.Assertions.assertThat(billed.getBuyerLastName()).isEqualTo("Muster");
        org.assertj.core.api.Assertions.assertThat(billed.getBuyerStreet()).isEqualTo("Gasse 1");
        org.assertj.core.api.Assertions.assertThat(unbilled.getBuyerLastName()).as("no invoice, nothing to keep").isNull();
    }

    @Test
    void theInvoiceRemembersHowItWasPaid() {
        Payment payment = payment(PaymentStatus.REQUIRES_PAYMENT);
        redemption();
        when(bookingClient.updatePaymentStatus(1L, "SUCCEEDED")).thenReturn(true);
        when(stripeService.describePaymentMethod("pi_1")).thenReturn("Google Pay (Mastercard •••• 4444)");

        webhook("payment_intent.succeeded");

        org.assertj.core.api.Assertions.assertThat(payment.getPaymentMethodLabel()).isEqualTo("Google Pay (Mastercard •••• 4444)");
    }

    @Test
    void theInvoiceMailCarriesTheInvoiceOnce() {
        payment(PaymentStatus.REQUIRES_PAYMENT);
        when(bookingClient.updatePaymentStatus(1L, "SUCCEEDED")).thenReturn(true);
        byte[] pdf = "%PDF-1.4".getBytes();
        when(invoicePdfService.generate(any(), any())).thenReturn(pdf);

        webhook("payment_intent.succeeded");
        verify(notificationClient).sendPaymentSucceeded(eq(2L), any(), any(), any(),
                org.mockito.ArgumentMatchers.isNull(), org.mockito.ArgumentMatchers.isNull());

        service.issueInvoice(1L);
        service.issueInvoice(1L);

        verify(notificationClient).sendInvoice(eq(2L), any(), any(), any(), org.mockito.ArgumentMatchers.startsWith("RE-"), eq(pdf));
    }

    @Test
    void withoutThePdfTheInvoiceMailStillGoesOut() {
        payment(PaymentStatus.REQUIRES_PAYMENT);
        when(bookingClient.updatePaymentStatus(1L, "SUCCEEDED")).thenReturn(true);
        when(invoicePdfService.generate(any(), any())).thenThrow(new IllegalStateException("font missing"));

        webhook("payment_intent.succeeded");
        service.issueInvoice(1L);

        verify(notificationClient).sendInvoice(eq(2L), any(), any(), any(), any(), org.mockito.ArgumentMatchers.isNull());
    }
}
