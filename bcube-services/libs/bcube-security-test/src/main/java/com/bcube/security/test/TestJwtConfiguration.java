package com.bcube.security.test;

import com.bcube.security.BcubeJwt;
import org.springframework.boot.test.context.TestConfiguration;
import org.springframework.context.annotation.Bean;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.security.oauth2.jwt.NimbusJwtDecoder;

/**
 * Makes a service under test trust {@link TestTokens}: a decoder with the test public key and the
 * same issuer/audience/expiry checks as production. It replaces bcube-security's JWKS decoder
 * (that one backs off when a JwtDecoder bean exists), so tests need no running user-service.
 * Import it next to the Testcontainers configuration.
 */
@TestConfiguration(proxyBeanMethods = false)
public class TestJwtConfiguration {

    @Bean
    JwtDecoder testJwtDecoder() {
        NimbusJwtDecoder decoder = NimbusJwtDecoder.withPublicKey(TestTokens.publicKey())
                .signatureAlgorithm(BcubeJwt.ALGORITHM)
                .build();
        decoder.setJwtValidator(BcubeJwt.validator());
        return decoder;
    }
}
