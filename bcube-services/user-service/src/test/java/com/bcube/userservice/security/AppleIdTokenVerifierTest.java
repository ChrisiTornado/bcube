package com.bcube.userservice.security;

import com.nimbusds.jose.jwk.RSAKey;
import com.nimbusds.jose.jwk.gen.RSAKeyGenerator;
import com.nimbusds.jose.jwk.JWKSet;
import com.nimbusds.jose.jwk.source.ImmutableJWKSet;
import org.junit.jupiter.api.Test;
import org.springframework.security.oauth2.jose.jws.SignatureAlgorithm;
import org.springframework.security.oauth2.jwt.JwsHeader;
import org.springframework.security.oauth2.jwt.JwtClaimsSet;
import org.springframework.security.oauth2.jwt.JwtEncoderParameters;
import org.springframework.security.oauth2.jwt.NimbusJwtDecoder;
import org.springframework.security.oauth2.jwt.NimbusJwtEncoder;
import org.springframework.web.server.ResponseStatusException;

import java.time.Instant;
import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

/** The checks on Apple's identity token, with a local key standing in for Apple's. */
class AppleIdTokenVerifierTest {

    private final RSAKey key = generate();
    private final AppleIdTokenVerifier verifier = new AppleIdTokenVerifier(List.of("at.bcube.app", "at.bcube.web"),
            NimbusJwtDecoder.withPublicKey(rsa()).build());

    private static RSAKey generate() {
        try {
            return new RSAKeyGenerator(2048).keyID("apple-test").generate();
        } catch (Exception e) {
            throw new IllegalStateException(e);
        }
    }

    private java.security.interfaces.RSAPublicKey rsa() {
        try {
            return key.toRSAPublicKey();
        } catch (Exception e) {
            throw new IllegalStateException(e);
        }
    }

    private String token(String issuer, String audience, String nonce, Instant expires) {
        NimbusJwtEncoder encoder = new NimbusJwtEncoder(new ImmutableJWKSet<>(new JWKSet(key)));
        JwtClaimsSet claims = JwtClaimsSet.builder().issuer(issuer).audience(List.of(audience)).subject("apple-sub")
                .issuedAt(expires.minusSeconds(600)).expiresAt(expires)
                .claim("email", "ada@privaterelay.appleid.com").claim("email_verified", "true").claim("nonce", nonce).build();
        return encoder.encode(JwtEncoderParameters.from(JwsHeader.with(SignatureAlgorithm.RS256).keyId("apple-test").build(), claims)).getTokenValue();
    }

    private final Instant later = Instant.now().plusSeconds(600);

    @Test
    void acceptsAValidToken() {
        String raw = "raw-nonce";
        AppleIdTokenVerifier.AppleIdentity identity = verifier.verify(
                token(AppleIdTokenVerifier.ISSUER, "at.bcube.app", AppleIdTokenVerifier.sha256Hex(raw), later), raw);
        assertThat(identity.subject()).isEqualTo("apple-sub");
        assertThat(identity.email()).isEqualTo("ada@privaterelay.appleid.com");
        assertThat(identity.emailVerified()).isTrue();
    }

    @Test
    void refusesAnotherAppsToken() {
        String raw = "raw-nonce";
        assertThatThrownBy(() -> verifier.verify(token(AppleIdTokenVerifier.ISSUER, "com.someone.else", AppleIdTokenVerifier.sha256Hex(raw), later), raw))
                .isInstanceOf(ResponseStatusException.class);
    }

    @Test
    void refusesAWrongNonce() {
        assertThatThrownBy(() -> verifier.verify(token(AppleIdTokenVerifier.ISSUER, "at.bcube.app", AppleIdTokenVerifier.sha256Hex("other"), later), "raw-nonce"))
                .isInstanceOf(ResponseStatusException.class);
    }

    @Test
    void refusesAnotherIssuerAndExpiredTokens() {
        String raw = "raw-nonce";
        String hash = AppleIdTokenVerifier.sha256Hex(raw);
        assertThatThrownBy(() -> verifier.verify(token("https://evil.example", "at.bcube.app", hash, later), raw))
                .isInstanceOf(ResponseStatusException.class);
        assertThatThrownBy(() -> verifier.verify(token(AppleIdTokenVerifier.ISSUER, "at.bcube.app", hash, Instant.now().minusSeconds(3600)), raw))
                .isInstanceOf(ResponseStatusException.class);
    }

    @Test
    void isOffWithoutClientIds() {
        AppleIdTokenVerifier off = new AppleIdTokenVerifier(List.of(), NimbusJwtDecoder.withPublicKey(rsa()).build());
        assertThat(off.enabled()).isFalse();
        assertThatThrownBy(() -> off.verify("x", "y")).isInstanceOf(ResponseStatusException.class);
    }
}
