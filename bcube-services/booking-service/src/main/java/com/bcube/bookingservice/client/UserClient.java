package com.bcube.bookingservice.client;

import com.bcube.bookingservice.exception.UserNotFoundException;
import com.bcube.bookingservice.service.dto.Classes.UserDto;
import com.bcube.bookingservice.service.dto.response.ApiResponse;
import com.bcube.security.InternalKeyFilter;
import lombok.RequiredArgsConstructor;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.core.ParameterizedTypeReference;
import org.springframework.http.HttpHeaders;
import org.springframework.stereotype.Service;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.HttpClientErrorException;
import org.springframework.web.client.RestClientResponseException;

import java.util.function.Consumer;

@Service
@RequiredArgsConstructor
public class UserClient {
    @Value("${user-service.base-url}")
    private String userServiceBaseUrl;

    @Value("${user-service.internal-url}")
    private String userServiceInternalUrl;

    @Value("${bcube.security.internal-service-key}")
    private String internalServiceKey;

    private final RestClient.Builder restClientBuilder;

    public boolean userExists(Long userId, String token) {
        try {
            restClientBuilder.build()
                    .get()
                    .uri(userServiceBaseUrl + "/" + userId)
                    .headers(headers -> headers.setBearerAuth(token))
                    .retrieve()
                    .toBodilessEntity();
            return true;
        } catch (HttpClientErrorException.NotFound e) {
            return false;
        }
    }

    /** Looked up with the calling user's own token (user-service allows self or admin). */
    public UserDto getUserById(Long userId, String token) {
        return fetchUser(userServiceBaseUrl + "/" + userId, headers -> headers.setBearerAuth(token));
    }

    /**
     * Looked up as a service, via user-service's /internal/users endpoint and the shared
     * X-Internal-Key - for the reminder job and the Stripe-webhook-driven confirmation, where no
     * user token is in scope.
     */
    public UserDto getUserByIdAsService(Long userId) {
        return fetchUser(userServiceInternalUrl + "/" + userId,
                headers -> headers.set(InternalKeyFilter.HEADER, internalServiceKey));
    }

    private UserDto fetchUser(String url, Consumer<HttpHeaders> auth) {
        try {
            ApiResponse<UserDto> response = restClientBuilder.build()
                    .get()
                    .uri(url)
                    .headers(auth)
                    .retrieve()
                    .body(new ParameterizedTypeReference<ApiResponse<UserDto>>() {});

            if (response == null || response.getData() == null) {
                throw new UserNotFoundException("User nicht gefunden");
            }

            return response.getData();
        } catch (HttpClientErrorException.NotFound e) {
            return null;
        } catch (RestClientResponseException e) {
            throw new RuntimeException("Fehler beim Abrufen des Users: " + e.getMessage(), e);
        }
    }
}
