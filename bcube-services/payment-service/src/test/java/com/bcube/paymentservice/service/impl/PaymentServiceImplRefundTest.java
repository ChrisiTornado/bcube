package com.bcube.paymentservice.service.impl;

import com.bcube.paymentservice.persistance.repository.PaymentRefundRepository;

import com.bcube.paymentservice.client.BookingClient;
import com.bcube.paymentservice.client.NotificationClient;
import com.bcube.paymentservice.client.UserClient;
import com.bcube.paymentservice.persistance.entity.Payment;
import com.bcube.paymentservice.persistance.entity.PaymentStatus;
import com.bcube.paymentservice.persistance.repository.PaymentRepository;
import com.bcube.paymentservice.persistance.repository.VoucherRedemptionRepository;
import com.bcube.paymentservice.service.dto.request.RefundRequest;
import com.bcube.paymentservice.service.invoice.InvoicePdfService;
import com.bcube.paymentservice.service.stripe.StripeService;
import com.bcube.paymentservice.service.voucher.VoucherService;
import com.stripe.model.Refund;
import org.junit.jupiter.api.Test;
import tools.jackson.databind.ObjectMapper;

import java.util.Optional;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

class PaymentServiceImplRefundTest {

    private final PaymentRepository paymentRepository = mock(PaymentRepository.class);
    private final StripeService stripeService = mock(StripeService.class);

    private final PaymentRefundRepository refundRepository = mock(PaymentRefundRepository.class);

    private final PaymentServiceImpl service = new PaymentServiceImpl(
            paymentRepository, stripeService, mock(BookingClient.class), mock(NotificationClient.class),
            mock(UserClient.class), mock(InvoicePdfService.class), mock(VoucherService.class),
            mock(VoucherRedemptionRepository.class), mock(ObjectMapper.class), refundRepository
    );

    private Payment payment(PaymentStatus status, int finalCents, int refundedCents) {
        Payment payment = Payment.builder()
                .id(10L).bookingId(1L).userId(2L)
                .status(status).finalAmountCents(finalCents).refundedAmountCents(refundedCents)
                .stripePaymentIntentId("pi_1")
                .build();
        when(paymentRepository.findFirstForUpdateByBookingIdOrderByIdDesc(1L)).thenReturn(Optional.of(payment));
        when(paymentRepository.save(any())).thenAnswer(call -> call.getArgument(0));
        Refund refund = new Refund();
        refund.setId("re_1");
        when(stripeService.createRefund(anyString(), anyLong(), anyString())).thenReturn(refund);
        return payment;
    }

    private static RefundRequest percent(int percentage) {
        return new RefundRequest(percentage);
    }

    @Test
    void refundsAddUpInsteadOfOverwriting() {
        Payment payment = payment(PaymentStatus.SUCCEEDED, 4000, 0);

        service.refund(1L, percent(25));
        service.refund(1L, percent(25));

        assertThat(payment.getRefundedAmountCents()).isEqualTo(2000);
        assertThat(payment.getStatus()).isEqualTo(PaymentStatus.PARTIALLY_REFUNDED);
        verify(stripeService).createRefund("pi_1", 1000, "refund-10-0");
        verify(stripeService).createRefund("pi_1", 1000, "refund-10-1000");
    }

    @Test
    void aRefundIsCappedAtWhatIsLeft() {
        Payment payment = payment(PaymentStatus.PARTIALLY_REFUNDED, 4000, 2000);

        service.refund(1L, percent(100));

        verify(stripeService).createRefund("pi_1", 2000, "refund-10-2000");
        assertThat(payment.getRefundedAmountCents()).isEqualTo(4000);
        assertThat(payment.getStatus()).isEqualTo(PaymentStatus.REFUNDED);
    }

    @Test
    void aFullyRefundedPaymentIsNotRefundedAgain() {
        payment(PaymentStatus.REFUNDED, 4000, 4000);

        assertThatThrownBy(() -> service.refund(1L, percent(50)))
                .isInstanceOf(IllegalStateException.class)
                .hasMessage("Diese Zahlung wurde bereits vollständig erstattet");
        verify(stripeService, never()).createRefund(anyString(), anyLong(), anyString());
    }

    @Test
    void anUnpaidPaymentCannotBeRefunded() {
        payment(PaymentStatus.REQUIRES_PAYMENT, 4000, 0);

        assertThatThrownBy(() -> service.refund(1L, percent(100))).isInstanceOf(IllegalStateException.class);
        verify(stripeService, never()).createRefund(anyString(), anyLong(), anyString());
    }

    @Test
    void aFreeBookingHasNothingToRefund() {
        Payment payment = payment(PaymentStatus.FREE, 0, 0);

        service.refund(1L, percent(100));

        assertThat(payment.getStatus()).isEqualTo(PaymentStatus.FREE);
        verify(stripeService, never()).createRefund(anyString(), anyLong(), anyString());
    }

    @Test
    void aRefundOfAnInvoicedPaymentGetsACreditNote() {
        Payment payment = payment(PaymentStatus.SUCCEEDED, 4000, 0);
        payment.setInvoiceNumber("RE-2026-000010");
        when(refundRepository.save(any())).thenAnswer(call -> {
            com.bcube.paymentservice.persistance.entity.PaymentRefund r = call.getArgument(0);
            if (r.getId() == null) {
                r.setId(3L);
            }
            return r;
        });

        service.refund(1L, percent(50));

        var saved = org.mockito.ArgumentCaptor.forClass(com.bcube.paymentservice.persistance.entity.PaymentRefund.class);
        verify(refundRepository, times(2)).save(saved.capture());
        var creditNote = saved.getValue();
        assertThat(creditNote.getAmountCents()).isEqualTo(2000);
        assertThat(creditNote.getPaymentId()).isEqualTo(10L);
        assertThat(creditNote.getStripeRefundId()).isEqualTo("re_1");
        assertThat(creditNote.getCreditNoteNumber()).matches("GS-\\d{4}-000003");
    }

    @Test
    void noCreditNoteWithoutAnInvoice() {
        payment(PaymentStatus.SUCCEEDED, 4000, 0);

        service.refund(1L, percent(100));

        verify(refundRepository, never()).save(any());
    }
}
