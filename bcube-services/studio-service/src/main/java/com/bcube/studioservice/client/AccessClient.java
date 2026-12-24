package com.bcube.studioservice.client;

import com.bcube.security.InternalKeyFilter;
import com.bcube.studioservice.service.dto.response.ApiResponse;
import lombok.RequiredArgsConstructor;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.core.ParameterizedTypeReference;
import org.springframework.stereotype.Service;
import org.springframework.web.client.RestClient;

import java.util.Collection;
import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;

/** access-service's lock overview (Nuki's state plus the codes on each lock). */
@Service
@RequiredArgsConstructor
public class AccessClient {

    @Value("${access-service.internal-url}")
    private String accessServiceUrl;

    @Value("${bcube.security.internal-service-key}")
    private String internalServiceKey;

    private final RestClient.Builder restClientBuilder;

    /** Opens the door of this lock now; true when Nuki is in mock mode (nothing really opened). */
    public boolean openLock(Long smartlockId) {
        ApiResponse<Map<String, Boolean>> response = restClientBuilder.build()
                .post()
                .uri(accessServiceUrl + "/smartlocks/" + smartlockId + "/open")
                .headers(headers -> headers.set(InternalKeyFilter.HEADER, internalServiceKey))
                .retrieve()
                .body(new ParameterizedTypeReference<ApiResponse<Map<String, Boolean>>>() {});
        return response != null && response.getData() != null && Boolean.TRUE.equals(response.getData().get("mock"));
    }

    /** Whether Nuki knows this lock; always true while Nuki is in mock mode. */
    public boolean lockExists(Long smartlockId) {
        ApiResponse<Map<String, Boolean>> response = restClientBuilder.build()
                .get()
                .uri(accessServiceUrl + "/smartlocks/" + smartlockId)
                .headers(headers -> headers.set(InternalKeyFilter.HEADER, internalServiceKey))
                .retrieve()
                .body(new ParameterizedTypeReference<ApiResponse<Map<String, Boolean>>>() {});
        return response != null && response.getData() != null && Boolean.TRUE.equals(response.getData().get("exists"));
    }

    public Map<String, Object> lockOverview(Collection<Long> smartlockIds) {
        String ids = smartlockIds.stream().map(String::valueOf).collect(Collectors.joining(","));
        ApiResponse<Map<String, Object>> response = restClientBuilder.build()
                .get()
                .uri(accessServiceUrl + "/smartlocks" + (ids.isEmpty() ? "" : "?ids=" + ids))
                .headers(headers -> headers.set(InternalKeyFilter.HEADER, internalServiceKey))
                .retrieve()
                .body(new ParameterizedTypeReference<ApiResponse<Map<String, Object>>>() {});
        return response == null || response.getData() == null ? Map.of("locks", List.of()) : response.getData();
    }
}
