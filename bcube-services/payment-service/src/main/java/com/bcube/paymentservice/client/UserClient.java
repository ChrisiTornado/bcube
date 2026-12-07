package com.bcube.paymentservice.client;

import org.springframework.web.client.RestClientException;

import lombok.extern.slf4j.Slf4j;

import com.bcube.paymentservice.exception.UserNotFoundException;
import com.bcube.paymentservice.service.dto.response.ApiResponse;
import lombok.RequiredArgsConstructor;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.core.ParameterizedTypeReference;
import org.springframework.stereotype.Service;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientResponseException;

/**
 * The buyer's name/email for invoices, via user-service's internal endpoint (X-Internal-Key): it is
 * read when an invoice is issued (from the Stripe webhook, no user in scope) and saved with it.
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class UserClient {
    @Value("${user-service.internal-url}")
    private String userServiceInternalUrl;

    @Value("${bcube.security.internal-service-key}")
    private String internalServiceKey;

    private final RestClient.Builder restClientBuilder;

    /** The user, or null when unknown (e.g. account deleted) or user-service is unreachable. */
    public UserDto findUser(Long userId) {
        try {
            ApiResponse<UserDto> response = restClientBuilder.build()
                    .get()
                    .uri(userServiceInternalUrl + "/" + userId)
                    .headers(headers -> headers.set("X-Internal-Key", internalServiceKey))
                    .retrieve()
                    .body(new ParameterizedTypeReference<ApiResponse<UserDto>>() {});
            return response != null ? response.getData() : null;
        } catch (RestClientException e) {
            log.warn("Käuferdaten für User {} nicht abrufbar: {}", userId, e.getMessage());
            return null;
        }
    }
}
