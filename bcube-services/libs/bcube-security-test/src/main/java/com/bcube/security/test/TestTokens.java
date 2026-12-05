package com.bcube.security.test;

import com.bcube.security.BcubeJwt;
import com.nimbusds.jose.JOSEException;
import com.nimbusds.jose.JWSAlgorithm;
import com.nimbusds.jose.JWSHeader;
import com.nimbusds.jose.crypto.RSASSASigner;
import com.nimbusds.jose.jwk.JWKSet;
import com.nimbusds.jose.jwk.RSAKey;
import com.nimbusds.jose.jwk.gen.RSAKeyGenerator;
import com.nimbusds.jwt.JWTClaimsSet;
import com.nimbusds.jwt.SignedJWT;

import java.security.interfaces.RSAPublicKey;
import java.time.Instant;
import java.util.Date;
import java.util.List;
import java.util.function.UnaryOperator;

/**
 * RS256 tokens for tests, shaped like the ones user-service issues (issuer, audience, subject =
 * email, {@code userId} and {@code roles} claims). Signed with a key pair generated once per test
 * JVM; {@link TestJwtConfiguration} makes the service under test trust exactly that key.
 *
 * <pre>{@code
 * String admin = TestTokens.user(1L, "ADMIN");
 * String expired = TestTokens.token(1L, claims -> claims.expirationTime(new Date(0)), "USER");
 * }</pre>
 */
public final class TestTokens {

    private static final RSAKey KEY = generate("bcube-test-key");
    private static final RSAKey FOREIGN_KEY = generate("foreign-key");

    private TestTokens() {
    }

    /** A valid token for this user with these roles (e.g. "USER", "ADMIN"). */
    public static String user(long userId, String... roles) {
        return token(userId, UnaryOperator.identity(), roles);
    }

    /** A token whose claims are changed by {@code customizer} (wrong issuer, expired, ...). */
    public static String token(long userId, UnaryOperator<JWTClaimsSet.Builder> customizer, String... roles) {
        return sign(KEY, customizer.apply(claims(userId, roles)).build());
    }

    /** Correct claims, but signed by a key the service does not trust. */
    public static String signedWithForeignKey(long userId, String... roles) {
        return sign(FOREIGN_KEY, claims(userId, roles).build());
    }

    public static RSAPublicKey publicKey() {
        try {
            return KEY.toRSAPublicKey();
        } catch (JOSEException e) {
            throw new IllegalStateException(e);
        }
    }

    /** The public key as a JWKS document, like user-service's /.well-known/jwks.json. */
    public static String jwkSetJson() {
        return new JWKSet(KEY.toPublicJWK()).toString();
    }

    private static JWTClaimsSet.Builder claims(long userId, String... roles) {
        Instant now = Instant.now();
        return new JWTClaimsSet.Builder()
                .issuer(BcubeJwt.ISSUER)
                .audience(BcubeJwt.AUDIENCE)
                .subject("user" + userId + "@example.com")
                .claim("userId", userId)
                .claim("roles", List.of(roles))
                .issueTime(Date.from(now))
                .expirationTime(Date.from(now.plusSeconds(300)));
    }

    private static String sign(RSAKey key, JWTClaimsSet claims) {
        try {
            SignedJWT jwt = new SignedJWT(new JWSHeader.Builder(JWSAlgorithm.RS256).keyID(key.getKeyID()).build(), claims);
            jwt.sign(new RSASSASigner(key));
            return jwt.serialize();
        } catch (JOSEException e) {
            throw new IllegalStateException(e);
        }
    }

    private static RSAKey generate(String keyId) {
        try {
            return new RSAKeyGenerator(2048).keyID(keyId).generate();
        } catch (JOSEException e) {
            throw new IllegalStateException(e);
        }
    }
}
