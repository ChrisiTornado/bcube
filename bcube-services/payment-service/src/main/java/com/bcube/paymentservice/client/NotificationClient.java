package com.bcube.paymentservice.client;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientResponseException;

import java.util.HashMap;
import java.util.Map;

/**
 * Fires payment-related emails via user-service, which only knows the paying user's id - unlike
 * booking-service, payment-service never resolves the user's email itself, so the payload here
 * carries userId and user-service's NotificationController looks the user up. Same shared
 * X-Internal-Key auth as BookingClient (there's no user JWT in scope on the Stripe webhook path).
 * Best-effort: a failure here is logged and never blocks the payment operation it's attached to.
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class NotificationClient {
    @Value("${notification-service.base-url}")
    private String notificationServiceBaseUrl;

    @Value("${bcube.security.internal-service-key}")
    private String internalServiceKey;

    private final RestClient.Builder restClientBuilder;

    /** The receipt mail; [invoicePdf] (may be null) is attached as the invoice. */
    public void sendPaymentSucceeded(Long userId, String studioName, String date, String amount, String invoiceNumber, byte[] invoicePdf) {
        Map<String, Object> body = new HashMap<>();
        body.put("userId", userId);
        body.put("studioName", studioName);
        body.put("date", date);
        body.put("amount", amount);
        if (invoicePdf != null) {
            body.put("invoiceNumber", invoiceNumber);
            body.put("invoicePdf", java.util.Base64.getEncoder().encodeToString(invoicePdf));
        }
        post("/payment-succeeded", body);
    }

    /** The invoice after the visit, attached as PDF (null: only the note where to find it). */
    public void sendInvoice(Long userId, String studioName, String date, String amount, String invoiceNumber, byte[] invoicePdf) {
        Map<String, Object> body = new HashMap<>();
        body.put("userId", userId);
        body.put("studioName", studioName);
        body.put("date", date);
        body.put("amount", amount);
        if (invoicePdf != null) {
            body.put("invoiceNumber", invoiceNumber);
            body.put("invoicePdf", java.util.Base64.getEncoder().encodeToString(invoicePdf));
        }
        post("/invoice", body);
    }

    public void sendPaymentFailed(Long userId, String studioName, String date) {
        Map<String, Object> body = new HashMap<>();
        body.put("userId", userId);
        body.put("studioName", studioName);
        body.put("date", date);
        post("/payment-failed", body);
    }

    public void sendRefundProcessed(Long userId, String studioName, String amount) {
        Map<String, Object> body = new HashMap<>();
        body.put("userId", userId);
        body.put("studioName", studioName);
        body.put("amount", amount);
        post("/refund-processed", body);
    }

    private void post(String path, Object body) {
        try {
            restClientBuilder.build()
                    .post()
                    .uri(notificationServiceBaseUrl + path)
                    .headers(headers -> headers.set("X-Internal-Key", internalServiceKey))
                    .body(body)
                    .retrieve()
                    .toBodilessEntity();
        } catch (RestClientResponseException e) {
            log.error("Benachrichtigung ({}) konnte nicht gesendet werden: {}", path, e.getMessage(), e);
        } catch (Exception e) {
            log.error("Benachrichtigung ({}) konnte nicht gesendet werden: {}", path, e.getMessage(), e);
        }
    }
}
