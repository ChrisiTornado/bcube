package com.bcube.paymentservice;

import com.nimbusds.jose.JWSAlgorithm;
import com.nimbusds.jose.JWSHeader;
import com.nimbusds.jose.crypto.MACSigner;
import com.nimbusds.jwt.JWTClaimsSet;
import com.nimbusds.jwt.SignedJWT;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.context.annotation.Import;
import org.springframework.test.context.ActiveProfiles;

import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.time.Instant;
import java.util.Date;
import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;

/** The shared bcube-security chain with payment-service's own rules. */
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT)
@Import(TestcontainersConfiguration.class)
@ActiveProfiles("test")
class PaymentSecurityTest {

    @Value("${local.server.port}")
    private int port;

    @Value("${JWT_SECRET}")
    private String jwtSecret;

    private final HttpClient client = HttpClient.newHttpClient();

    private String token(String... roles) throws Exception {
        JWTClaimsSet claims = new JWTClaimsSet.Builder()
                .subject("someone@example.com")
                .claim("userId", 1)
                .claim("roles", List.of(roles))
                .expirationTime(Date.from(Instant.now().plusSeconds(300)))
                .build();
        SignedJWT jwt = new SignedJWT(new JWSHeader(JWSAlgorithm.HS256), claims);
        jwt.sign(new MACSigner(jwtSecret.getBytes(StandardCharsets.UTF_8)));
        return jwt.serialize();
    }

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
        assertThat(status("GET", "/api/admin/payments/vouchers", token("USER"))).isEqualTo(403);
        assertThat(status("GET", "/api/admin/payments/vouchers", token("ADMIN"))).isEqualTo(200);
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
}
