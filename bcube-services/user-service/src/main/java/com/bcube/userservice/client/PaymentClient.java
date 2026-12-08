package com.bcube.userservice.client;

import com.bcube.userservice.service.dto.response.ApiResponse;
import java.util.List;
import org.springframework.web.client.RestClientException;
import org.springframework.core.ParameterizedTypeReference;
import com.bcube.security.InternalKeyFilter;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.web.client.RestClient;

import java.util.Map;

/**
 * Grants the welcome voucher at registration. Wrapped in try/catch everywhere it's called -
 * a payment-service outage (or the abuse guard silently rejecting a duplicate phone) must
 * never fail registration itself.
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class PaymentClient {
    @Value("${payment-service.base-url}")
    private String paymentServiceBaseUrl;

    private final RestClient.Builder restClientBuilder;

    public void grantWelcomeVoucher(Long userId, String phone, String token) {
        try {
            restClientBuilder.build()
                    .post()
                    .uri(paymentServiceBaseUrl + "/vouchers/welcome-grant")
                    .headers(headers -> headers.setBearerAuth(token))
                    .body(Map.of("userId", userId, "phone", phone))
                    .retrieve()
                    .toBodilessEntity();
        } catch (Exception e) {
            log.warn("Willkommensgutschein für Nutzer {} konnte nicht vergeben werden: {}", userId, e.getMessage());
        }
    }

    @Value("${payment-service.internal-url}")
    private String paymentServiceInternalUrl;

    @Value("${bcube.security.internal-service-key}")
    private String internalServiceKey;

    /** The user's payments, refunds and vouchers for the data export. Fails the export when unreachable. */
    public Map<String, Object> exportFor(Long userId) {
        try {
            ApiResponse<Map<String, Object>> response = restClientBuilder.build()
                    .get()
                    .uri(paymentServiceInternalUrl + "/users/" + userId + "/export")
                    .headers(headers -> headers.set(InternalKeyFilter.HEADER, internalServiceKey))
                    .retrieve()
                    .body(new ParameterizedTypeReference<ApiResponse<Map<String, Object>>>() {});
            return response == null || response.getData() == null ? Map.of() : response.getData();
        } catch (RestClientException e) {
            throw new IllegalStateException("Zahlungen für den Export nicht abrufbar: " + e.getMessage(), e);
        }
    }

    /**
     * Removes the user's Stripe customer and with it the saved cards, before the account goes.
     * A failure is logged, not thrown: the account deletion must not hang on Stripe.
     */
    public void deleteCustomer(Long userId) {
        try {
            restClientBuilder.build()
                    .delete()
                    .uri(paymentServiceInternalUrl + "/users/" + userId + "/customer")
                    .headers(headers -> headers.set(InternalKeyFilter.HEADER, internalServiceKey))
                    .retrieve()
                    .toBodilessEntity();
        } catch (RestClientException e) {
            log.error("Gespeicherte Karten von Nutzer {} nicht gelöscht: {}", userId, e.getMessage());
        }
    }
}
