package com.bcube.accessservice.client;

import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.client.JdkClientHttpRequestFactory;
import org.springframework.stereotype.Component;
import org.springframework.web.client.RestClient;

import java.net.http.HttpClient;
import java.time.Duration;
import java.util.HashMap;
import java.util.Map;

/**
 * Tells the team about a problem that needs a person (user-service mails them and drops repeats).
 * Best effort: a failure is only logged, the caller carries on.
 */
@Slf4j
@Component
public class OpsAlertClient {
    private final RestClient restClient;
    private final String internalServiceKey;

    public OpsAlertClient(@Value("${notification-service.base-url}") String baseUrl,
                          @Value("${bcube.security.internal-service-key}") String internalServiceKey) {
        JdkClientHttpRequestFactory requestFactory = new JdkClientHttpRequestFactory(
                HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(3)).build());
        requestFactory.setReadTimeout(Duration.ofSeconds(5));
        this.restClient = RestClient.builder().baseUrl(baseUrl).requestFactory(requestFactory).build();
        this.internalServiceKey = internalServiceKey;
    }

    /** kind: see user-service OpsAlertKind. */
    public void send(String kind, Long bookingId, String studioName, String when, String detail) {
        Map<String, Object> body = new HashMap<>();
        body.put("kind", kind);
        body.put("bookingId", bookingId);
        body.put("studioName", studioName);
        body.put("when", when);
        body.put("detail", detail);
        try {
            restClient.post().uri("/ops-alert")
                    .headers(headers -> headers.set("X-Internal-Key", internalServiceKey))
                    .body(body)
                    .retrieve()
                    .toBodilessEntity();
        } catch (Exception e) {
            log.error("Ops-Alert {} konnte nicht gesendet werden: {}", kind, e.getMessage());
        }
    }
}
