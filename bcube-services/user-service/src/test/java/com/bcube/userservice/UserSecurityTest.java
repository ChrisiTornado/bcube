package com.bcube.userservice;

import com.bcube.security.BcubeJwt;
import com.bcube.security.test.TestTokens;
import com.bcube.userservice.security.JwtTokenProvider;
import com.nimbusds.jose.jwk.RSAKey;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.context.annotation.Import;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.security.oauth2.jwt.NimbusJwtDecoder;
import org.springframework.test.context.ActiveProfiles;

import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;

/** The shared bcube-security chain plus user-service's own Google sign-in chain and token issuing. */
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT)
@Import(TestcontainersConfiguration.class)
@ActiveProfiles("test")
class UserSecurityTest {

    @Value("${local.server.port}")
    private int port;

    @Autowired
    private JwtTokenProvider jwtTokenProvider;

    @Autowired
    private RSAKey jwtSigningKey;

    // Never follows redirects (default), so the Google redirect itself can be checked.
    private final HttpClient client = HttpClient.newHttpClient();

    /** Signed by this service's real signing key, exactly like a login. */
    private String token(String... roles) {
        return jwtTokenProvider.generateToken("someone@example.com", 1L, List.of(roles));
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
    void otherServicesCanCheckOurTokensWithThePublishedKeysAlone() {
        // What studio/booking/payment do: no secret, only the public JWKS endpoint.
        NimbusJwtDecoder decoder = NimbusJwtDecoder
                .withJwkSetUri("http://localhost:" + port + "/.well-known/jwks.json")
                .jwsAlgorithm(BcubeJwt.ALGORITHM)
                .build();
        decoder.setJwtValidator(BcubeJwt.validator());

        Jwt jwt = decoder.decode(token("ADMIN"));

        assertThat(jwt.getSubject()).isEqualTo("someone@example.com");
        assertThat(jwt.getClaimAsString("iss")).isEqualTo(BcubeJwt.ISSUER);
        assertThat(jwt.getAudience()).containsExactly(BcubeJwt.AUDIENCE);
        assertThat(jwt.getClaimAsStringList("roles")).containsExactly("ADMIN");
        // The configured key ID (JWT_KEY_ID, may differ per machine), so the right public key is picked.
        assertThat(jwt.getHeaders()).containsEntry("kid", jwtSigningKey.getKeyID());
    }

    @Test
    void theJwksEndpointIsPublicAndHasNoPrivateKeyParts() throws Exception {
        HttpResponse<String> response = send("GET", "/.well-known/jwks.json", null);

        assertThat(response.statusCode()).isEqualTo(200);
        assertThat(response.body()).contains("\"kty\":\"RSA\"").contains("\"n\":").doesNotContain("\"d\":");
    }

    @Test
    void tokensFromAnyOtherKeyAreRejected() throws Exception {
        assertThat(send("GET", "/api/users/1", TestTokens.signedWithForeignKey(1L, "ADMIN")).statusCode()).isEqualTo(401);
    }

    @Test
    void googleSignInStillRedirectsToGoogle() throws Exception {
        HttpResponse<String> response = send("GET", "/oauth2/authorization/google", null);

        assertThat(response.statusCode()).isEqualTo(302);
        assertThat(response.headers().firstValue("Location").orElse("")).startsWith("https://accounts.google.com/");
    }

    /** Wrong URLs are the client's mistake: 404/405, never 500 (see bcube-security ClientErrors). */
    @Test
    void wrongUrlsAreClientErrorsNotServerErrors() throws Exception {
        HttpResponse<String> notANumber = send("GET", "/api/users/abc", token("ADMIN")); // matches /{id}
        assertThat(notANumber.statusCode()).isEqualTo(404);
        assertThat(notANumber.body()).contains("Nicht gefunden"); // still the API's usual JSON envelope
        assertThat(send("GET", "/api/users/1/does-not-exist", token("ADMIN")).statusCode()).isEqualTo(404);
        assertThat(send("GET", "/api/auth/login", null).statusCode()).isEqualTo(405);
    }
}
