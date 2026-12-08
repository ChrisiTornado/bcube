package com.bcube.studioservice;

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

/** The shared bcube-security chain as this service sees it: token checks, roles, public paths. */
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT)
@Import(TestcontainersConfiguration.class)
@ActiveProfiles("test")
class StudioSecurityTest {

    @Value("${local.server.port}")
    private int port;

    private final HttpClient client = HttpClient.newHttpClient();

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
        assertThat(createStudio(TestTokens.user(1L, "USER")).statusCode()).isEqualTo(403);
    }

    @Test
    void onlyAdminsMayOpenADoorRemotely() throws Exception {
        HttpRequest.Builder open = HttpRequest.newBuilder(URI.create("http://localhost:" + port + "/api/admin/studios/locks/5/open"))
                .header("Content-Type", "application/json")
                .POST(HttpRequest.BodyPublishers.ofString("{\"reason\":\"Test\"}"));
        assertThat(client.send(open.build(), HttpResponse.BodyHandlers.ofString()).statusCode()).isEqualTo(401);
        open.header("Authorization", "Bearer " + TestTokens.user(1L, "USER"));
        assertThat(client.send(open.build(), HttpResponse.BodyHandlers.ofString()).statusCode()).isEqualTo(403);
    }

    @Test
    void adminRouteWithAdminTokenPassesSecurity() throws Exception {
        // The empty body fails validation - what matters is that security let the request through.
        assertThat(createStudio(TestTokens.user(1L, "ADMIN")).statusCode()).isNotIn(401, 403);
    }

    @Test
    void tokenSignedWithAnotherKeyIsUnauthorized() throws Exception {
        assertThat(createStudio(TestTokens.signedWithForeignKey(1L, "ADMIN")).statusCode()).isEqualTo(401);
    }

    @Test
    void tokenForAnotherAudienceIsUnauthorized() throws Exception {
        String foreignAudience = TestTokens.token(1L, claims -> claims.audience("other-api"), "ADMIN");
        assertThat(createStudio(foreignAudience).statusCode()).isEqualTo(401);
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

    private int status(String method, String path, String bearerToken) throws Exception {
        HttpRequest.Builder request = HttpRequest.newBuilder(URI.create("http://localhost:" + port + path))
                .method(method, HttpRequest.BodyPublishers.noBody());
        if (bearerToken != null) {
            request.header("Authorization", "Bearer " + bearerToken);
        }
        return client.send(request.build(), HttpResponse.BodyHandlers.discarding()).statusCode();
    }

    /** Wrong URLs are the client's mistake: 404/405, never 500 (see bcube-security ClientErrors). */
    @Test
    void wrongUrlsAreClientErrorsNotServerErrors() throws Exception {
        String admin = TestTokens.user(1L, "ADMIN");
        assertThat(status("GET", "/api/admin/studios", admin)).isEqualTo(405); // only POST/PUT/DELETE exist
        assertThat(status("GET", "/api/studios/abc", null)).isEqualTo(404); // matches /{id}, not a number
        assertThat(status("GET", "/api/studios/1/does-not-exist", null)).isEqualTo(404);
    }
}
