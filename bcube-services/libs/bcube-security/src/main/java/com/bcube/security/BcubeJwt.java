package com.bcube.security;

import org.springframework.security.oauth2.core.DelegatingOAuth2TokenValidator;
import org.springframework.security.oauth2.core.OAuth2TokenValidator;
import org.springframework.security.oauth2.jose.jws.SignatureAlgorithm;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.security.oauth2.jwt.JwtClaimNames;
import org.springframework.security.oauth2.jwt.JwtClaimValidator;
import org.springframework.security.oauth2.jwt.JwtIssuerValidator;
import org.springframework.security.oauth2.jwt.JwtTimestampValidator;

import java.time.Duration;
import java.util.Collection;

/**
 * The token contract between user-service (issues tokens) and every other service (checks them).
 * Both sides use these constants, so they cannot drift apart.
 */
public final class BcubeJwt {

    /** Tokens are signed by user-service's private RSA key; the others only know the public key. */
    public static final SignatureAlgorithm ALGORITHM = SignatureAlgorithm.RS256;

    /** {@code iss} claim. */
    public static final String ISSUER = "bcube-user-service";

    /** {@code aud} claim: tokens for the bcube API (not for some other system using the same key). */
    public static final String AUDIENCE = "bcube";

    /** Tolerated clock difference between the issuing and the checking pod. */
    public static final Duration CLOCK_SKEW = Duration.ofSeconds(30);

    private BcubeJwt() {
    }

    /** Checks expiry/not-before, issuer and audience. The signature is checked by the decoder. */
    public static OAuth2TokenValidator<Jwt> validator() {
        return new DelegatingOAuth2TokenValidator<>(
                new JwtTimestampValidator(CLOCK_SKEW),
                new JwtIssuerValidator(ISSUER),
                new JwtClaimValidator<Collection<String>>(JwtClaimNames.AUD,
                        audience -> audience != null && audience.contains(AUDIENCE)));
    }
}
