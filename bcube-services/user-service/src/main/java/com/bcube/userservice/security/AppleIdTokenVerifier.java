package com.bcube.userservice.security;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpStatus;
import org.springframework.security.oauth2.core.DelegatingOAuth2TokenValidator;
import org.springframework.security.oauth2.core.OAuth2Error;
import org.springframework.security.oauth2.core.OAuth2TokenValidator;
import org.springframework.security.oauth2.core.OAuth2TokenValidatorResult;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.security.oauth2.jwt.JwtException;
import org.springframework.security.oauth2.jwt.JwtValidators;
import org.springframework.security.oauth2.jwt.NimbusJwtDecoder;
import org.springframework.stereotype.Component;
import org.springframework.web.server.ResponseStatusException;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.util.HexFormat;
import java.util.List;

/**
 * Checks an identity token from Sign in with Apple: Apple's signature (keys from
 * appleid.apple.com), issuer, expiry, that it was issued for one of our apps
 * ({@code bcube.apple.client-ids}: the iOS bundle id and the web Services ID) and that it carries
 * the client's nonce, so a token can't be replayed by someone else.
 */
@Component
public class AppleIdTokenVerifier {

    public static final String ISSUER = "https://appleid.apple.com";
    private static final String KEYS = ISSUER + "/auth/keys";

    private final List<String> clientIds;
    private final JwtDecoder decoder;

    @Autowired
    public AppleIdTokenVerifier(@Value("${bcube.apple.client-ids:}") List<String> clientIds) {
        this(clientIds, NimbusJwtDecoder.withJwkSetUri(KEYS).build());
    }

    /** For tests: any decoder (e.g. with a local key); the checks below stay the same. */
    public AppleIdTokenVerifier(List<String> clientIds, JwtDecoder decoder) {
        this.clientIds = clientIds.stream().map(String::trim).filter(id -> !id.isEmpty()).toList();
        if (decoder instanceof NimbusJwtDecoder nimbus) {
            nimbus.setJwtValidator(validator());
        }
        this.decoder = decoder;
    }

    public boolean enabled() {
        return !clientIds.isEmpty();
    }

    public AppleIdentity verify(String identityToken, String rawNonce) {
        if (!enabled()) {
            throw new ResponseStatusException(HttpStatus.SERVICE_UNAVAILABLE, "Die Anmeldung mit Apple ist nicht eingerichtet");
        }
        Jwt jwt;
        try {
            jwt = decoder.decode(identityToken);
        } catch (JwtException e) {
            throw new ResponseStatusException(HttpStatus.UNAUTHORIZED, "Die Anmeldung mit Apple ist fehlgeschlagen");
        }
        OAuth2TokenValidatorResult result = validator().validate(jwt);
        if (result.hasErrors() || !sha256Hex(rawNonce).equals(jwt.getClaimAsString("nonce"))) {
            throw new ResponseStatusException(HttpStatus.UNAUTHORIZED, "Die Anmeldung mit Apple ist fehlgeschlagen");
        }
        String clientId = jwt.getAudience().stream().filter(clientIds::contains).findFirst().orElse(null);
        return new AppleIdentity(jwt.getSubject(), jwt.getClaimAsString("email"), isTrue(jwt.getClaim("email_verified")), clientId);
    }

    private OAuth2TokenValidator<Jwt> validator() {
        OAuth2TokenValidator<Jwt> audience = jwt -> jwt.getAudience() != null && jwt.getAudience().stream().anyMatch(clientIds::contains)
                ? OAuth2TokenValidatorResult.success()
                : OAuth2TokenValidatorResult.failure(new OAuth2Error("invalid_token", "not issued for bcube", null));
        return new DelegatingOAuth2TokenValidator<>(JwtValidators.createDefaultWithIssuer(ISSUER), audience);
    }

    /** Apple sends email_verified as "true" (string) or true. */
    private static boolean isTrue(Object claim) {
        return Boolean.TRUE.equals(claim) || "true".equals(claim);
    }

    public static String sha256Hex(String value) {
        try {
            return HexFormat.of().formatHex(MessageDigest.getInstance("SHA-256").digest(value.getBytes(StandardCharsets.UTF_8)));
        } catch (NoSuchAlgorithmException e) {
            throw new IllegalStateException(e);
        }
    }

    /** @param clientId which of our client ids the token is for (the app's bundle id or the web's services id) */
    public record AppleIdentity(String subject, String email, boolean emailVerified, String clientId) {
    }
}
