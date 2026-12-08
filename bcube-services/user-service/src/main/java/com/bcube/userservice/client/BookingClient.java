package com.bcube.userservice.client;

import java.util.Map;
import java.util.List;
import org.springframework.web.client.RestClientException;
import com.bcube.security.InternalKeyFilter;
import com.bcube.userservice.service.dto.response.ApiResponse;
import lombok.RequiredArgsConstructor;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.core.ParameterizedTypeReference;
import org.springframework.stereotype.Service;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientResponseException;

@Service
@RequiredArgsConstructor
public class BookingClient {
    @Value("${booking-service.base-url}")
    private String bookingServiceBaseUrl;

    private final RestClient.Builder restClientBuilder;

    /** Checked before an account is deleted - a user with a still-active (CONFIRMED/PENDING)
     * booking must cancel it first rather than have it silently disappear along with their
     * account. Forwards the calling admin's own JWT, same as every other cross-service call. */
    public boolean hasOpenBookings(Long userId, String token) {
        try {
            ApiResponse<Boolean> response = restClientBuilder.build()
                    .get()
                    .uri(bookingServiceBaseUrl + "/user/" + userId + "/has-open")
                    .headers(headers -> headers.setBearerAuth(token))
                    .retrieve()
                    .body(new ParameterizedTypeReference<ApiResponse<Boolean>>() {});

            return response != null && Boolean.TRUE.equals(response.getData());
        } catch (RestClientResponseException e) {
            throw new RuntimeException("Fehler beim Prüfen offener Buchungen: " + e.getMessage(), e);
        }
    }

    @Value("${booking-service.internal-url}")
    private String bookingServiceInternalUrl;

    @Value("${bcube.security.internal-service-key}")
    private String internalServiceKey;

    /** The user's bookings (with incidents) for the data export. Fails the export when unreachable. */
    public List<Map<String, Object>> exportFor(Long userId) {
        try {
            ApiResponse<List<Map<String, Object>>> response = restClientBuilder.build()
                    .get()
                    .uri(bookingServiceInternalUrl + "/users/" + userId + "/export")
                    .headers(headers -> headers.set(InternalKeyFilter.HEADER, internalServiceKey))
                    .retrieve()
                    .body(new ParameterizedTypeReference<ApiResponse<List<Map<String, Object>>>>() {});
            return response == null || response.getData() == null ? List.of() : response.getData();
        } catch (RestClientException e) {
            throw new IllegalStateException("Buchungen für den Export nicht abrufbar: " + e.getMessage(), e);
        }
    }
}
