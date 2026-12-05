package com.bcube.security;

import com.bcube.security.test.TestTokens;
import com.sun.net.httpserver.HttpServer;
import org.junit.jupiter.api.AfterAll;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.Test;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.security.oauth2.jwt.JwtException;

import java.net.InetSocketAddress;
import java.nio.charset.StandardCharsets;
import java.util.Date;
import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

/**
 * The production decoder (JWKS over HTTP, as the services use it against user-service), tested
 * against a tiny local JWKS endpoint serving the TestTokens public key.
 */
class JwkSetJwtDecoderTest {

    private static HttpServer jwksServer;
    private static JwtDecoder decoder;

    @BeforeAll
    static void startJwksEndpoint() throws Exception {
        jwksServer = HttpServer.create(new InetSocketAddress("localhost", 0), 0);
        jwksServer.createContext("/.well-known/jwks.json", exchange -> {
            byte[] body = TestTokens.jwkSetJson().getBytes(StandardCharsets.UTF_8);
            exchange.getResponseHeaders().set("Content-Type", "application/json");
            exchange.sendResponseHeaders(200, body.length);
            exchange.getResponseBody().write(body);
            exchange.close();
        });
        jwksServer.start();

        String uri = "http://localhost:" + jwksServer.getAddress().getPort() + "/.well-known/jwks.json";
        decoder = new BcubeSecurityAutoConfiguration()
                .jwkSetJwtDecoder(new BcubeSecurityProperties(true, uri, null, false, List.of()));
    }

    @AfterAll
    static void stop() {
        jwksServer.stop(0);
    }

    @Test
    void acceptsAValidToken() {
        Jwt jwt = decoder.decode(TestTokens.user(7L, "ADMIN"));

        assertThat(jwt.getSubject()).isEqualTo("user7@example.com");
        assertThat(jwt.getClaimAsStringList("roles")).containsExactly("ADMIN");
        assertThat(RequestingUser.from(jwt)).isEqualTo(new RequestingUser(7L, true));
    }

    @Test
    void rejectsATokenSignedWithAnotherKey() {
        assertThatThrownBy(() -> decoder.decode(TestTokens.signedWithForeignKey(7L, "ADMIN")))
                .isInstanceOf(JwtException.class);
    }

    @Test
    void rejectsAnotherIssuer() {
        String token = TestTokens.token(7L, claims -> claims.issuer("someone-else"), "USER");
        assertThatThrownBy(() -> decoder.decode(token)).isInstanceOf(JwtException.class);
    }

    @Test
    void rejectsAnotherAudience() {
        String token = TestTokens.token(7L, claims -> claims.audience("other-api"), "USER");
        assertThatThrownBy(() -> decoder.decode(token)).isInstanceOf(JwtException.class);
    }

    @Test
    void rejectsAnExpiredToken() {
        String token = TestTokens.token(7L, claims -> claims.expirationTime(new Date(System.currentTimeMillis() - 120_000)), "USER");
        assertThatThrownBy(() -> decoder.decode(token)).isInstanceOf(JwtException.class);
    }
}
