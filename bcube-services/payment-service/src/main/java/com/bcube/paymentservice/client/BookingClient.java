package com.bcube.paymentservice.client;

import com.bcube.paymentservice.service.dto.response.ApiResponse;
import lombok.RequiredArgsConstructor;
import org.springframework.core.ParameterizedTypeReference;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientResponseException;

import java.util.Map;

@Service
@RequiredArgsConstructor
public class BookingClient {
    @Value("${booking-service.base-url}")
    private String bookingServiceBaseUrl;

    @Value("${bcube.security.internal-service-key}")
    private String internalServiceKey;

    private final RestClient.Builder restClientBuilder;

    /**
     * Called from the Stripe webhook handler, which has no user JWT to forward.
     * Authenticated via the shared X-Internal-Key secret instead. Returns whether the booking is
     * confirmed: after a successful payment, false means it must be refunded (the booking expired,
     * was cancelled, or its door code could not be created). A failure here is intentionally left
     * to propagate as a non-2xx response to Stripe, which retries the webhook automatically.
     */
    public boolean updatePaymentStatus(Long bookingId, String status) {
        try {
            ApiResponse<Map<String, Boolean>> response = restClientBuilder.build()
                    .patch()
                    .uri(bookingServiceBaseUrl + "/" + bookingId + "/payment-status")
                    .headers(headers -> headers.set("X-Internal-Key", internalServiceKey))
                    .body(Map.of("status", status))
                    .retrieve()
                    .body(new ParameterizedTypeReference<ApiResponse<Map<String, Boolean>>>() {});
            return response != null && response.getData() != null
                    && Boolean.TRUE.equals(response.getData().get("confirmed"));
        } catch (RestClientResponseException e) {
            throw new RuntimeException("Fehler beim Aktualisieren des Buchungsstatus: " + e.getMessage(), e);
        }
    }
}
