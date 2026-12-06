package com.bcube.paymentservice;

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

/** The shared bcube-security chain with payment-service's own rules. */
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT)
@Import(TestcontainersConfiguration.class)
@ActiveProfiles("test")
class PaymentSecurityTest {

    @Value("${local.server.port}")
    private int port;

    private final HttpClient client = HttpClient.newHttpClient();

    private int status(String method, String path, String bearerToken) throws Exception {
        HttpRequest.Builder request = HttpRequest.newBuilder(URI.create("http://localhost:" + port + path))
                .header("Content-Type", "application/json")
                .method(method, method.equals("GET") ? HttpRequest.BodyPublishers.noBody() : HttpRequest.BodyPublishers.ofString("{}"));
        if (bearerToken != null) {
            request.header("Authorization", "Bearer " + bearerToken);
        }
        return client.send(request.build(), HttpResponse.BodyHandlers.discarding()).statusCode();
    }

    @Test
    void voucherAdministrationIsAdminOnly() throws Exception {
        assertThat(status("GET", "/api/admin/payments/vouchers", null)).isEqualTo(401);
        assertThat(status("GET", "/api/admin/payments/vouchers", TestTokens.user(1L, "USER"))).isEqualTo(403);
        assertThat(status("GET", "/api/admin/payments/vouchers", TestTokens.user(1L, "ADMIN"))).isEqualTo(200);
    }

    @Test
    void onlyAdminsMayRefundThroughThePublicApi() throws Exception {
        // A user gets money back only by cancelling (booking-service -> /internal/payments).
        assertThat(status("POST", "/api/payments/1/refund", TestTokens.user(1L, "USER"))).isEqualTo(403);
        assertThat(status("POST", "/api/payments/1/refund", TestTokens.user(1L, "ADMIN"))).isNotIn(401, 403);
    }

    @Test
    void theInternalRefundNeedsTheInternalKeyNotAUserToken() throws Exception {
        assertThat(status("POST", "/internal/payments/1/refund", null)).isIn(401, 403);
        assertThat(status("POST", "/internal/payments/1/refund", TestTokens.user(1L, "ADMIN"))).isIn(401, 403);
    }

    @Test
    void paymentsNeedAToken() throws Exception {
        assertThat(status("GET", "/api/payments/user/1", null)).isEqualTo(401);
    }

    @Test
    void stripeWebhookNeedsNoToken() throws Exception {
        // Rejected for the missing Stripe signature, not by Spring Security.
        assertThat(status("POST", "/api/payments/webhook", null)).isNotIn(401, 403);
    }

    /** Wrong URLs are the client's mistake: 404/405, never 500 (see bcube-security ClientErrors). */
    @Test
    void wrongUrlsAreClientErrorsNotServerErrors() throws Exception {
        String admin = TestTokens.user(1L, "ADMIN");
        assertThat(status("GET", "/api/payments/admin", admin)).isEqualTo(404); // matches /{id}, not a number
        assertThat(status("GET", "/api/payments/1/does-not-exist", admin)).isEqualTo(404);
        assertThat(status("PATCH", "/api/admin/payments/vouchers", admin)).isEqualTo(405);
    }
}
