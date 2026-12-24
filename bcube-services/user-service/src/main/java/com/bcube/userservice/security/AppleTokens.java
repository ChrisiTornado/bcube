package com.bcube.userservice.security;

import com.bcube.security.util.TextPatterns;
import com.nimbusds.jose.JOSEException;
import com.nimbusds.jose.JWSAlgorithm;
import com.nimbusds.jose.JWSHeader;
import com.nimbusds.jose.crypto.ECDSASigner;
import com.nimbusds.jwt.JWTClaimsSet;
import com.nimbusds.jwt.SignedJWT;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.MediaType;
import org.springframework.stereotype.Component;
import org.springframework.util.LinkedMultiValueMap;
import org.springframework.util.MultiValueMap;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientException;

import javax.crypto.Cipher;
import javax.crypto.spec.GCMParameterSpec;
import javax.crypto.spec.SecretKeySpec;
import java.nio.ByteBuffer;
import java.nio.charset.StandardCharsets;
import java.security.GeneralSecurityException;
import java.security.KeyFactory;
import java.security.MessageDigest;
import java.security.SecureRandom;
import java.security.interfaces.ECPrivateKey;
import java.security.spec.PKCS8EncodedKeySpec;
import java.time.Instant;
import java.util.Base64;
import java.util.Date;
import java.util.Map;
import java.util.Optional;

/**
 * Apple's tokens for an account that signed in with Apple. App Store rule 5.1.1(v): deleting such
 * an account must also revoke its Apple tokens. For that, the sign-in's one-time authorization
 * code is exchanged for a refresh token (stored encrypted), which {@link #revoke} hands back to
 * Apple when the account is deleted.
 *
 * <p>Needs the Sign in with Apple key: APPLE_TEAM_ID, APPLE_KEY_ID and APPLE_PRIVATE_KEY (the .p8
 * file). Without it nothing is exchanged or revoked; sign-in itself still works.
 */
@Slf4j
@Component
public class AppleTokens {
    static final String APPLE = "https://appleid.apple.com";

    private final String teamId;
    private final String keyId;
    private final ECPrivateKey privateKey;
    private final SecretKeySpec storageKey;
    private final String webRedirectUri;
    private final RestClient http;
    private final SecureRandom random = new SecureRandom();

    public AppleTokens(@Value("${bcube.apple.team-id:}") String teamId,
                       @Value("${bcube.apple.key-id:}") String keyId,
                       @Value("${bcube.apple.private-key:}") String privateKeyPem,
                       @Value("${frontend.url:}") String frontendUrl,
                       RestClient.Builder http) {
        this.teamId = teamId == null ? "" : teamId.trim();
        this.keyId = keyId == null ? "" : keyId.trim();
        this.privateKey = privateKeyPem == null || privateKeyPem.isBlank() ? null : parse(privateKeyPem);
        this.storageKey = privateKey == null ? null : new SecretKeySpec(sha256("bcube-apple-refresh-token:" + privateKeyPem.trim()), "AES");
        // Must equal the web's redirectURI (window.location.origin + "/auth/apple") exactly.
        this.webRedirectUri = (frontendUrl == null ? "" : frontendUrl.trim().replaceAll(TextPatterns.TRAILING_SLASHES, "")) + "/auth/apple";
        this.http = http.clone().baseUrl(APPLE).build(); // clone: the builder bean is shared
        if (privateKey != null && (this.teamId.isEmpty() || this.keyId.isEmpty())) {
            log.warn("APPLE_PRIVATE_KEY ist gesetzt, aber APPLE_TEAM_ID oder APPLE_KEY_ID fehlt: Apple-Tokens werden nicht widerrufen");
        }
    }

    public boolean enabled() {
        return privateKey != null && !teamId.isEmpty() && !keyId.isEmpty();
    }

    /**
     * Exchanges the sign-in's authorization code for a refresh token, encrypted for storage. Empty
     * when not set up or Apple refuses (the sign-in goes on; only the later revocation is missing).
     */
    public Optional<String> exchange(String authorizationCode, String clientId, boolean web) {
        if (!enabled() || authorizationCode == null || authorizationCode.isBlank()) {
            return Optional.empty();
        }
        MultiValueMap<String, String> form = form(clientId);
        form.add("grant_type", "authorization_code");
        form.add("code", authorizationCode);
        if (web) {
            form.add("redirect_uri", webRedirectUri);
        }
        try {
            Map<?, ?> response = http.post().uri("/auth/token").contentType(MediaType.APPLICATION_FORM_URLENCODED)
                    .body(form).retrieve().body(Map.class);
            Object refreshToken = response == null ? null : response.get("refresh_token");
            return refreshToken instanceof String token && !token.isBlank() ? Optional.of(seal(token)) : Optional.empty();
        } catch (RestClientException e) {
            log.warn("Apple-Code für {} nicht eingelöst: {}", clientId, e.getMessage());
            return Optional.empty();
        }
    }

    /** Revokes a stored (encrypted) refresh token. False when that did not work: logged, never thrown. */
    public boolean revoke(String sealedRefreshToken, String clientId) {
        if (sealedRefreshToken == null || clientId == null) {
            return true; // nothing to revoke
        }
        if (!enabled()) {
            log.warn("Apple-Token nicht widerrufen: Sign in with Apple-Schlüssel nicht eingerichtet (APPLE_TEAM_ID/KEY_ID/PRIVATE_KEY)");
            return false;
        }
        try {
            MultiValueMap<String, String> form = form(clientId);
            form.add("token", open(sealedRefreshToken));
            form.add("token_type_hint", "refresh_token");
            http.post().uri("/auth/revoke").contentType(MediaType.APPLICATION_FORM_URLENCODED)
                    .body(form).retrieve().toBodilessEntity();
            return true;
        } catch (RestClientException | IllegalStateException e) {
            log.warn("Apple-Token für {} nicht widerrufen: {}", clientId, e.getMessage());
            return false;
        }
    }

    private MultiValueMap<String, String> form(String clientId) {
        MultiValueMap<String, String> form = new LinkedMultiValueMap<>();
        form.add("client_id", clientId);
        form.add("client_secret", clientSecret(clientId, Instant.now()));
        return form;
    }

    /** Apple's client secret: an ES256 JWT signed with the Sign in with Apple key, valid 5 minutes. */
    String clientSecret(String clientId, Instant now) {
        JWTClaimsSet claims = new JWTClaimsSet.Builder()
                .issuer(teamId).subject(clientId).audience(APPLE)
                .issueTime(Date.from(now)).expirationTime(Date.from(now.plusSeconds(300)))
                .build();
        SignedJWT jwt = new SignedJWT(new JWSHeader.Builder(JWSAlgorithm.ES256).keyID(keyId).build(), claims);
        try {
            jwt.sign(new ECDSASigner(privateKey));
        } catch (JOSEException e) {
            throw new IllegalStateException("Apple-Client-Secret nicht signierbar", e);
        }
        return jwt.serialize();
    }

    /** AES-GCM with a key derived from the Apple key: the database alone does not reveal the token. */
    String seal(String plain) {
        try {
            byte[] iv = new byte[12];
            random.nextBytes(iv);
            Cipher cipher = Cipher.getInstance("AES/GCM/NoPadding");
            cipher.init(Cipher.ENCRYPT_MODE, storageKey, new GCMParameterSpec(128, iv));
            byte[] encrypted = cipher.doFinal(plain.getBytes(StandardCharsets.UTF_8));
            return Base64.getEncoder().encodeToString(ByteBuffer.allocate(iv.length + encrypted.length).put(iv).put(encrypted).array());
        } catch (GeneralSecurityException e) {
            throw new IllegalStateException(e);
        }
    }

    String open(String sealed) {
        try {
            byte[] all = Base64.getDecoder().decode(sealed);
            Cipher cipher = Cipher.getInstance("AES/GCM/NoPadding");
            cipher.init(Cipher.DECRYPT_MODE, storageKey, new GCMParameterSpec(128, all, 0, 12));
            return new String(cipher.doFinal(all, 12, all.length - 12), StandardCharsets.UTF_8);
        } catch (GeneralSecurityException | IllegalArgumentException e) {
            throw new IllegalStateException("Gespeichertes Apple-Token nicht lesbar (Schlüssel gewechselt?)", e);
        }
    }

    /** The .p8 file's content; line breaks may be written as \n in an env var. */
    private static ECPrivateKey parse(String pem) {
        String base64 = pem.replace("\\n", "\n")
                .replaceAll(TextPatterns.PEM_MARKERS, "")
                .replaceAll(TextPatterns.WHITESPACE, "");
        try {
            return (ECPrivateKey) KeyFactory.getInstance("EC").generatePrivate(new PKCS8EncodedKeySpec(Base64.getDecoder().decode(base64)));
        } catch (GeneralSecurityException | IllegalArgumentException | ClassCastException e) {
            throw new IllegalStateException("APPLE_PRIVATE_KEY ist kein gültiger .p8-Schlüssel", e);
        }
    }

    private static byte[] sha256(String value) {
        try {
            return MessageDigest.getInstance("SHA-256").digest(value.getBytes(StandardCharsets.UTF_8));
        } catch (GeneralSecurityException e) {
            throw new IllegalStateException(e);
        }
    }
}
