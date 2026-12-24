package com.bcube.paymentservice.service;

import com.bcube.security.RequestingUser;
import com.bcube.paymentservice.service.dto.request.CreatePaymentIntentRequest;
import com.bcube.paymentservice.service.dto.request.RefundRequest;
import com.bcube.paymentservice.service.dto.response.PaymentResponse;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;

public interface PaymentService {
    PaymentResponse createPaymentIntent(CreatePaymentIntentRequest request);
    PaymentResponse getById(Long id, RequestingUser requester);
    PaymentResponse getByBookingId(Long bookingId, RequestingUser requester);
    Page<PaymentResponse> getByUserId(Long userId, Pageable pageable, RequestingUser requester);
    /**
     * Refunds a share of the payment for a booking. Refunds add up and never exceed the amount
     * paid. Callers are trusted (admin or booking-service's storno); there is no user check here.
     */
    PaymentResponse refund(Long bookingId, RefundRequest request);
    void confirmCardVerification(Long bookingId, RequestingUser requester);

    /** Stops the payment of a booking that will not happen and gives its voucher back (booking-service). */
    void cancel(Long bookingId);

    /** Issues and mails the invoice of a settled booking; nothing when nothing is billable. */
    void issueInvoice(Long bookingId);
    void handleWebhookEvent(String payload, String sigHeader);

    /**
     * Asks Stripe whether the booking's payment went through and, if so, confirms it as the
     * webhook would (idempotent). The page calls it after the card step: the booking no longer
     * depends on the webhook arriving.
     */
    void syncWithStripe(Long bookingId, RequestingUser requester);

    /** The same for one payment, by id (the background check of open payments). */
    void syncWithStripe(Long paymentId);

    /** Ids of card payments still waiting, created after [since]. */
    java.util.List<Long> openCardPaymentIds(java.time.Instant since);
    byte[] generateCreditNotePdf(Long paymentId, Long creditNoteId, RequestingUser requester, String bearerToken);
    byte[] generateInvoicePdf(Long id, RequestingUser requester, String bearerToken);

    /** Saves the buyer on every billable payment of this user that lacks it (before the account is deleted). */
    void keepBuyerForInvoices(Long userId);
}
