package com.bcube.paymentservice.controller;

import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import java.util.Map;
import com.bcube.paymentservice.service.SavedCardService;
import com.bcube.paymentservice.service.dto.request.CreatePaymentIntentRequest;

import com.bcube.paymentservice.service.PaymentService;
import com.bcube.paymentservice.service.dto.request.RefundRequest;
import com.bcube.paymentservice.service.dto.response.PaymentResponse;
import com.bcube.paymentservice.service.dto.response.ApiResponse;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

/**
 * Server-to-server endpoints of payment-service. Under /internal/**, so only callers with the
 * shared X-Internal-Key get through (bcube-security), and the Ingress never routes it.
 */
@RestController
@RequiredArgsConstructor
@RequestMapping("/internal/payments")
public class InternalPaymentController {
    private final PaymentService paymentService;
    private final SavedCardService savedCardService;


    /**
     * user-service, before an account is deleted: the saved cards go with it. The invoices stay (kept
     * 7 years by law), so the buyer's name and address are saved on every billable payment first:
     * after the deletion nobody can read them from the account any more.
     */
    @DeleteMapping("/users/{userId}/customer")
    public ResponseEntity<Void> deleteCustomer(@PathVariable Long userId) {
        paymentService.keepBuyerForInvoices(userId);
        savedCardService.deleteCustomer(userId);
        return ResponseEntity.noContent().build();
    }

    /**
     * booking-service, for a new booking. Internal only: the request carries the price (from the
     * cube), so a client must never be able to send it itself.
     */
    @PostMapping("/intents")
    public ResponseEntity<ApiResponse<PaymentResponse>> createIntent(@Valid @RequestBody CreatePaymentIntentRequest request) {
        PaymentResponse response = paymentService.createPaymentIntent(request);
        return ResponseEntity.ok(new ApiResponse<>("Zahlung erfolgreich erstellt", response));
    }

    /** booking-service's storno: it applies the refund rules and sends the percentage. */
    @PostMapping("/{bookingId}/refund")
    public ResponseEntity<ApiResponse<PaymentResponse>> refund(@PathVariable Long bookingId, @Valid @RequestBody RefundRequest request) {
        PaymentResponse response = paymentService.refund(bookingId, request);
        return ResponseEntity.ok(new ApiResponse<>("Rückerstattung erfolgreich verarbeitet", response));
    }

    /** booking-service: checked out, over or cancelled - time for the invoice. */
    @PostMapping("/{bookingId}/invoice")
    public ResponseEntity<ApiResponse<Void>> invoice(@PathVariable Long bookingId) {
        paymentService.issueInvoice(bookingId);
        return ResponseEntity.ok(new ApiResponse<>("Rechnung erstellt", null));
    }

    /** booking-service: the booking expired unpaid, was left in the payment step, or failed to be created. */
    @PostMapping("/{bookingId}/cancel")
    public ResponseEntity<ApiResponse<Void>> cancel(@PathVariable Long bookingId) {
        paymentService.cancel(bookingId);
        return ResponseEntity.ok(new ApiResponse<>("Zahlung abgebrochen", null));
    }
}
