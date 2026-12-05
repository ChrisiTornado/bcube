package com.bcube.userservice;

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

/** The shared bcube-security chain plus user-service's own Google sign-in chain. */
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT)
@Import(TestcontainersConfiguration.class)
@ActiveProfiles("test")
class UserSecurityTest {

    @Value("${local.server.port}")
    private int port;

    @Value("${JWT_SECRET}")
    private String jwtSecret;

    // Never follows redirects (default), so the Google redirect itself can be checked.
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

    private HttpResponse<String> send(String method, String path, String bearerToken) throws Exception {
        HttpRequest.Builder request = HttpRequest.newBuilder(URI.create("http://localhost:" + port + path))
                .header("Content-Type", "application/json")
                .method(method, method.equals("GET") ? HttpRequest.BodyPublishers.noBody() : HttpRequest.BodyPublishers.ofString("{}"));
        if (bearerToken != null) {
            request.header("Authorization", "Bearer " + bearerToken);
        }
        return client.send(request.build(), HttpResponse.BodyHandlers.ofString());
    }

    @Test
    void adminRoutesNeedTheAdminRole() throws Exception {
        assertThat(send("GET", "/api/admin/users", null).statusCode()).isEqualTo(401);
        assertThat(send("GET", "/api/admin/users", token("USER")).statusCode()).isEqualTo(403);
        assertThat(send("GET", "/api/admin/users", token("ADMIN")).statusCode()).isNotIn(401, 403);
    }

    @Test
    void ownProfileNeedsAToken() throws Exception {
        assertThat(send("GET", "/api/users/1", null).statusCode()).isEqualTo(401);
    }

    @Test
    void authEndpointsArePublic() throws Exception {
        // The empty body fails validation - what matters is that no token was required.
        assertThat(send("POST", "/api/auth/login", null).statusCode()).isNotIn(401, 403);
    }

    @Test
    void internalUserLookupNeedsTheInternalKey() throws Exception {
        HttpRequest withKey = HttpRequest.newBuilder(URI.create("http://localhost:" + port + "/internal/users/999"))
                .header("X-Internal-Key", "test-internal-key").GET().build();

        assertThat(send("GET", "/internal/users/999", null).statusCode()).isIn(401, 403);
        // Even an admin user cannot call internal endpoints.
        assertThat(send("GET", "/internal/users/999", token("ADMIN")).statusCode()).isEqualTo(403);
        assertThat(client.send(withKey, HttpResponse.BodyHandlers.discarding()).statusCode()).isNotIn(401, 403);
    }

    @Test
    void notificationsAreInternalOnly() throws Exception {
        assertThat(send("POST", "/internal/notifications/booking-confirmed", token("USER")).statusCode()).isEqualTo(403);
        // The old public path no longer exists as an open route.
        assertThat(send("POST", "/api/notifications/booking-confirmed", null).statusCode()).isEqualTo(401);
    }

    @Test
    void googleSignInStillRedirectsToGoogle() throws Exception {
        HttpResponse<String> response = send("GET", "/oauth2/authorization/google", null);

        assertThat(response.statusCode()).isEqualTo(302);
        assertThat(response.headers().firstValue("Location").orElse("")).startsWith("https://accounts.google.com/");
    }
}
