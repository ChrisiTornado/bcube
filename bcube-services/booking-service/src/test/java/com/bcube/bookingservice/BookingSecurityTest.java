package com.bcube.bookingservice;

import com.bcube.security.test.TestTokens;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.context.annotation.Import;
import org.springframework.test.context.ActiveProfiles;

import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;

import static org.assertj.core.api.Assertions.assertThat;

/** The shared bcube-security chain with booking-service's own rules. */
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT)
@Import(TestcontainersConfiguration.class)
@ActiveProfiles("test")
class BookingSecurityTest {

    @Value("${local.server.port}")
    private int port;

    private final HttpClient client = HttpClient.newHttpClient();

    @Value("${INTERNAL_SERVICE_KEY}")
    private String internalKey;

    private int status(String method, String path, String bearerToken) throws Exception {
        return status(method, path, bearerToken, null);
    }

    private int status(String method, String path, String bearerToken, String internalServiceKey) throws Exception {
        HttpRequest.Builder request = HttpRequest.newBuilder(URI.create("http://localhost:" + port + path))
                .header("Content-Type", "application/json")
                .method(method, method.equals("GET") ? HttpRequest.BodyPublishers.noBody() : HttpRequest.BodyPublishers.ofString("{\"status\":\"FAILED\"}"));
        if (bearerToken != null) {
            request.header("Authorization", "Bearer " + bearerToken);
        }
        if (internalServiceKey != null) {
            request.header("X-Internal-Key", internalServiceKey);
        }
        return client.send(request.build(), HttpResponse.BodyHandlers.discarding()).statusCode();
    }

    private String body(String path, String bearerToken, String acceptLanguage) throws Exception {
        HttpRequest.Builder request = HttpRequest.newBuilder(URI.create("http://localhost:" + port + path))
                .header("Authorization", "Bearer " + bearerToken);
        if (acceptLanguage != null) {
            request.header("Accept-Language", acceptLanguage);
        }
        return client.send(request.build(), HttpResponse.BodyHandlers.ofString()).body();
    }

    /** The shared MessageLanguageFilter: English for Accept-Language en, German otherwise. */
    @Test
    void messagesFollowTheAcceptLanguage() throws Exception {
        String token = TestTokens.user(1L, "USER");
        assertThat(body("/api/bookings/987654", token, null)).contains("Buchung mit ID 987654 nicht gefunden");
        assertThat(body("/api/bookings/987654", token, "de-AT,de;q=0.9")).contains("Buchung mit ID 987654 nicht gefunden");
        assertThat(body("/api/bookings/987654", token, "en")).contains("Booking with ID 987654 not found");
    }

    @Test
    void paymentStatusCallbackNeedsTheInternalKey() throws Exception {
        String path = "/internal/bookings/999/payment-status";
        assertThat(status("PATCH", path, null)).isIn(401, 403);
        assertThat(status("PATCH", path, null, "wrong-key")).isIn(401, 403);
        // Even an admin user cannot call internal endpoints.
        assertThat(status("PATCH", path, TestTokens.user(1L, "ADMIN"))).isEqualTo(403);
        assertThat(status("PATCH", path, null, internalKey)).isNotIn(401, 403);
    }

    @Test
    void theInternalKeyDoesNotCountOnThePublicApi() throws Exception {
        assertThat(status("GET", "/api/bookings/1", null, internalKey)).isEqualTo(401);
    }

    @Test
    void theOldPublicPaymentStatusPathIsGone() throws Exception {
        assertThat(status("PATCH", "/api/bookings/1/payment-status", null, internalKey)).isEqualTo(401);
    }

    @Test
    void listingAllBookingsIsAdminOnly() throws Exception {
        assertThat(status("GET", "/api/bookings", null)).isEqualTo(401);
        assertThat(status("GET", "/api/bookings", TestTokens.user(1L, "USER"))).isEqualTo(403);
        assertThat(status("GET", "/api/bookings", TestTokens.user(1L, "ADMIN"))).isEqualTo(200);
    }

    @Test
    void incidentReportsAreAdminOnly() throws Exception {
        String user = TestTokens.user(1L, "USER");
        String admin = TestTokens.user(1L, "ADMIN");
        assertThat(status("GET", "/api/bookings/incidents", null)).isEqualTo(401);
        assertThat(status("GET", "/api/bookings/incidents", user)).isEqualTo(403);
        assertThat(status("GET", "/api/bookings/incidents/1", user)).isEqualTo(403);
        assertThat(status("GET", "/api/bookings/incidents/unresolved-count", user)).isEqualTo(403);
        assertThat(status("PATCH", "/api/bookings/incidents/1", user)).isEqualTo(403);
        assertThat(status("GET", "/api/bookings/incidents", admin)).isEqualTo(200);
        assertThat(status("GET", "/api/bookings/incidents/unresolved-count", admin)).isEqualTo(200);
        assertThat(status("GET", "/api/bookings/incidents/999", admin)).isEqualTo(404);
    }

    @Test
    void checkInAndOutNeedAToken() throws Exception {
        assertThat(status("POST", "/api/bookings/1/check-in", null)).isEqualTo(401);
        assertThat(status("POST", "/api/bookings/1/check-out", null)).isEqualTo(401);
    }

    @Test
    void deletingAStudiosBookingsIsAdminOnly() throws Exception {
        assertThat(status("DELETE", "/api/bookings/studio/1", TestTokens.user(1L, "USER"))).isEqualTo(403);
    }

    @Test
    void aSingleBookingNeedsAToken() throws Exception {
        assertThat(status("GET", "/api/bookings/1", null)).isEqualTo(401);
    }

    @Test
    void studioSlotsArePublicForGuests() throws Exception {
        assertThat(status("GET", "/api/bookings/studio/1/slots", null)).isNotIn(401, 403);
        assertThat(status("GET", "/api/bookings/rules", null)).isEqualTo(200);
    }

    /** Wrong URLs are the client's mistake: 404/405, never 500 (see bcube-security ClientErrors). */
    @Test
    void wrongUrlsAreClientErrorsNotServerErrors() throws Exception {
        String admin = TestTokens.user(1L, "ADMIN");
        assertThat(status("GET", "/api/bookings/admin", admin)).isEqualTo(404); // matches /{bookingId}
        assertThat(status("GET", "/api/bookings/studio/abc/slots", null)).isEqualTo(404);
        assertThat(status("GET", "/api/bookings/1/does-not-exist", admin)).isEqualTo(404);
    }
}
