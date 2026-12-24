package com.bcube.bookingservice.client;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientResponseException;

import java.util.HashMap;
import java.util.Map;

/**
 * Fires the booking-confirmed/cancelled emails via user-service (the only service with mail
 * configured). Authenticated with the shared X-Internal-Key secret rather than a forwarded user
 * JWT - the CONFIRMED path can run from an async Stripe-webhook callback with only a system JWT
 * in scope, so this mirrors the same shared-secret pattern already used for the payment-status
 * callback into this service, instead of juggling two different token shapes.
 * Best-effort: a failure here is logged and never blocks the booking operation it's attached to -
 * except for the reminder and door-code mails, which throw so that their job tries again.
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

    public void sendBookingConfirmed(String email, String firstName, String studioName, String date, String time) {
        post("/booking-confirmed", bookingBody(email, firstName, studioName, date, time, null));
    }

    public void sendBookingCancelled(String email, String firstName, String studioName, String date, String time, String refundNote) {
        post("/booking-cancelled", bookingBody(email, firstName, studioName, date, time, refundNote));
    }

    public void sendBookingReminder(String email, String firstName, String studioName, String date, String time) {
        send("/booking-reminder", bookingBody(email, firstName, studioName, date, time, null));
    }

    public void sendBookingCode(String email, String firstName, String studioName, String date, String time,
                                String code, String codeValidFrom) {
        Map<String, String> body = bookingBody(email, firstName, studioName, date, time, null);
        body.put("code", code);
        body.put("codeValidFrom", codeValidFrom);
        send("/booking-code", body);
    }

    /** A customer reported a problem with a cube; user-service mails the configured admins. */
    public void sendIncidentReported(Map<String, Object> body) {
        post("/incident-reported", body);
    }

    /**
     * A problem that needs a person (kind: see user-service OpsAlertKind). user-service mails the
     * team and drops repeats; a failure here is only logged.
     */
    public void sendOpsAlert(String kind, Long bookingId, String studioName, String when, String detail) {
        Map<String, Object> body = new HashMap<>();
        body.put("kind", kind);
        body.put("bookingId", bookingId);
        body.put("studioName", studioName);
        body.put("when", when);
        body.put("detail", detail);
        post("/ops-alert", body);
    }

    private Map<String, String> bookingBody(String email, String firstName, String studioName, String date, String time, String refundNote) {
        Map<String, String> body = new HashMap<>();
        body.put("email", email);
        body.put("firstName", firstName);
        body.put("studioName", studioName);
        body.put("date", date);
        body.put("time", time);
        if (refundNote != null) {
            body.put("refundNote", refundNote);
        }
        return body;
    }

    private void send(String path, Object body) {
        restClientBuilder.build()
                .post()
                .uri(notificationServiceBaseUrl + path)
                .headers(headers -> headers.set("X-Internal-Key", internalServiceKey))
                .body(body)
                .retrieve()
                .toBodilessEntity();
    }

    private void post(String path, Object body) {
        try {
            send(path, body);
        } catch (RestClientResponseException e) {
            log.error("Benachrichtigung ({}) konnte nicht gesendet werden: {}", path, e.getMessage(), e);
        } catch (Exception e) {
            log.error("Benachrichtigung ({}) konnte nicht gesendet werden: {}", path, e.getMessage(), e);
        }
    }
}
