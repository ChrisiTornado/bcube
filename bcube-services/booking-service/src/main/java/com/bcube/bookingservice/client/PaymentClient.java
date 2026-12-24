package com.bcube.bookingservice.client;

import com.bcube.bookingservice.service.dto.Classes.PaymentIntentDto;
import com.bcube.bookingservice.service.dto.request.CreatePaymentIntentRequest;
import com.bcube.bookingservice.service.dto.response.ApiResponse;
import tools.jackson.databind.ObjectMapper;
import lombok.RequiredArgsConstructor;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.core.ParameterizedTypeReference;
import org.springframework.stereotype.Service;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.HttpClientErrorException;
import org.springframework.web.client.RestClientResponseException;

import java.util.Map;

@Service
@RequiredArgsConstructor
public class PaymentClient {
    @Value("${payment-service.base-url}")
    private String paymentServiceBaseUrl;

    @Value("${payment-service.internal-url}")
    private String paymentServiceInternalUrl;

    @Value("${bcube.security.internal-service-key}")
    private String internalServiceKey;

    private final RestClient.Builder restClientBuilder;
    private final ObjectMapper objectMapper;

    /** Internal (X-Internal-Key): the price comes from here, so clients cannot call it. */
    public PaymentIntentDto createPaymentIntent(CreatePaymentIntentRequest request) {
        try {
            ApiResponse<PaymentIntentDto> response = restClientBuilder.build()
                    .post()
                    .uri(paymentServiceInternalUrl + "/intents")
                    .headers(headers -> headers.set("X-Internal-Key", internalServiceKey))
                    .body(request)
                    .retrieve()
                    .body(new ParameterizedTypeReference<ApiResponse<PaymentIntentDto>>() {});

            return response != null ? response.getData() : null;
        } catch (HttpClientErrorException.BadRequest e) {
            // Voucher/validation failures from payment-service - surface the real message
            // (e.g. "Gutschein wurde bereits eingelöst") instead of a generic 500.
            throw new IllegalArgumentException(extractMessage(e));
        } catch (RestClientResponseException e) {
            throw new RuntimeException("Fehler beim Erstellen der Zahlung: " + e.getMessage(), e);
        }
    }

    private String extractMessage(RestClientResponseException e) {
        try {
            ApiResponse<?> body = objectMapper.readValue(e.getResponseBodyAsString(), ApiResponse.class);
            return body.getMessage() != null ? body.getMessage() : "Zahlung konnte nicht erstellt werden";
        } catch (Exception parseError) {
            return "Zahlung konnte nicht erstellt werden";
        }
    }

    /**
     * Refunds through payment-service's internal endpoint, authenticated by the shared
     * X-Internal-Key: the public refund endpoint is admin-only, so a user can only get money back
     * by cancelling (the storno rules decide the percentage here, not the client). Refund failures
     * are logged by the caller and never block the storno itself - same operational tradeoff
     * already accepted for AccessCodeClient.deleteAccessCode failures.
     */
    public void refund(Long bookingId, int refundPercentage) {
        try {
            restClientBuilder.build()
                    .post()
                    .uri(paymentServiceInternalUrl + "/" + bookingId + "/refund")
                    .headers(headers -> headers.set("X-Internal-Key", internalServiceKey))
                    .body(Map.of("refundPercentage", refundPercentage))
                    .retrieve()
                    .toBodilessEntity();
        } catch (HttpClientErrorException.NotFound ignored) {
            // No payment exists for this booking (e.g. it was never actually confirmed) - nothing to refund.
        } catch (RestClientResponseException e) {
            throw new RuntimeException("Fehler bei der Rückerstattung: " + e.getMessage(), e);
        }
    }

    /** The booking is settled: issue (and mail) its invoice. Idempotent. */
    public void issueInvoice(Long bookingId) {
        try {
            restClientBuilder.build()
                    .post()
                    .uri(paymentServiceInternalUrl + "/" + bookingId + "/invoice")
                    .headers(headers -> headers.set("X-Internal-Key", internalServiceKey))
                    .retrieve()
                    .toBodilessEntity();
        } catch (HttpClientErrorException.NotFound ignored) {
            // No payment for this booking: nothing to invoice.
        }
    }

    /**
     * Stops the payment of a booking that will not happen (hold expired, left the payment step,
     * rolled back) and gives its voucher back. No payment for the booking: nothing to do.
     */
    public void cancelPayment(Long bookingId) {
        try {
            restClientBuilder.build()
                    .post()
                    .uri(paymentServiceInternalUrl + "/" + bookingId + "/cancel")
                    .headers(headers -> headers.set("X-Internal-Key", internalServiceKey))
                    .retrieve()
                    .toBodilessEntity();
        } catch (HttpClientErrorException.NotFound ignored) {
            // No payment for this booking.
        } catch (RestClientResponseException e) {
            throw new RuntimeException("Fehler beim Abbrechen der Zahlung: " + e.getMessage(), e);
        }
    }
}
