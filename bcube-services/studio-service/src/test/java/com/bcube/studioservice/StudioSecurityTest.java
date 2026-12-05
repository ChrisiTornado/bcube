package com.bcube.studioservice;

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

/** The shared bcube-security chain as this service sees it: token checks, roles, public paths. */
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT)
@Import(TestcontainersConfiguration.class)
@ActiveProfiles("test")
class StudioSecurityTest {

    @Value("${local.server.port}")
    private int port;

    @Value("${JWT_SECRET}")
    private String jwtSecret;

    private final HttpClient client = HttpClient.newHttpClient();

    private String token(String secret, String... roles) throws Exception {
        JWTClaimsSet claims = new JWTClaimsSet.Builder()
                .subject("someone@example.com")
                .claim("userId", 1)
                .claim("roles", List.of(roles))
                .issueTime(new Date())
                .expirationTime(Date.from(Instant.now().plusSeconds(300)))
                .build();
        SignedJWT jwt = new SignedJWT(new JWSHeader(JWSAlgorithm.HS256), claims);
        jwt.sign(new MACSigner(secret.getBytes(StandardCharsets.UTF_8)));
        return jwt.serialize();
    }

    private HttpResponse<String> createStudio(String bearerToken) throws Exception {
        HttpRequest.Builder request = HttpRequest.newBuilder(URI.create("http://localhost:" + port + "/api/admin/studios"))
                .header("Content-Type", "application/json")
                .POST(HttpRequest.BodyPublishers.ofString("{}"));
        if (bearerToken != null) {
            request.header("Authorization", "Bearer " + bearerToken);
        }
        return client.send(request.build(), HttpResponse.BodyHandlers.ofString());
    }

    @Test
    void adminRouteWithoutTokenIsUnauthorized() throws Exception {
        assertThat(createStudio(null).statusCode()).isEqualTo(401);
    }

    @Test
    void adminRouteWithUserTokenIsForbidden() throws Exception {
        assertThat(createStudio(token(jwtSecret, "USER")).statusCode()).isEqualTo(403);
    }

    @Test
    void adminRouteWithAdminTokenPassesSecurity() throws Exception {
        // The empty body fails validation - what matters is that security let the request through.
        assertThat(createStudio(token(jwtSecret, "ADMIN")).statusCode()).isNotIn(401, 403);
    }

    @Test
    void tokenSignedWithAnotherSecretIsUnauthorized() throws Exception {
        String forged = token("some-other-secret-that-is-long-enough-for-hs256-0123456789", "ADMIN");
        assertThat(createStudio(forged).statusCode()).isEqualTo(401);
    }

    @Test
    void healthProbesArePublicAndEveryResponseHasARequestId() throws Exception {
        HttpResponse<String> health = client.send(
                HttpRequest.newBuilder(URI.create("http://localhost:" + port + "/actuator/health")).GET().build(),
                HttpResponse.BodyHandlers.ofString());
        assertThat(health.statusCode()).isEqualTo(200);
        assertThat(health.headers().firstValue("X-Request-Id")).isPresent();

        // Also on responses rejected by Spring Security.
        assertThat(createStudio(null).headers().firstValue("X-Request-Id")).isPresent();
    }
}
