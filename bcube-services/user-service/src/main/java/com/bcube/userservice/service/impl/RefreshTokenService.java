package com.bcube.userservice.service.impl;

import org.springframework.http.HttpStatus;
import org.springframework.web.server.ResponseStatusException;
import com.bcube.userservice.persistance.entity.RefreshToken;
import com.bcube.userservice.persistance.repository.RefreshTokenRepository;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.security.SecureRandom;
import java.time.Duration;
import java.time.Instant;
import java.util.Base64;
import java.util.HexFormat;

/**
 * Long-lived sessions next to the short-lived access token. A refresh token is used once: each use
 * revokes it and hands out a new one. Using a revoked token again means it was copied, so all of
 * that user's sessions end. Logout, a new password and a Google takeover of an email account
 * revoke them too; deleting the account deletes them.
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class RefreshTokenService {
    private final RefreshTokenRepository repository;
    private final SecureRandom random = new SecureRandom();

    @Value("${jwt.refresh-expiration-days:30}")
    private long expirationDays;

    /** The user whose token was exchanged, and the new token. */
    public record Rotation(Long userId, String refreshToken) { }

    /** A new session for the user; returns the raw token (only its hash is kept). */
    @Transactional
    public String issue(Long userId) {
        byte[] raw = new byte[32];
        random.nextBytes(raw);
        String token = Base64.getUrlEncoder().withoutPadding().encodeToString(raw);
        Instant now = Instant.now();
        repository.save(RefreshToken.builder()
                .userId(userId)
                .tokenHash(sha256(token))
                .createdAt(now)
                .expiresAt(now.plus(Duration.ofDays(expirationDays)))
                .build());
        return token;
    }

    /** Exchanges a valid token for a new one; anything else is refused with 401. */
    @Transactional(noRollbackFor = ResponseStatusException.class)
    public Rotation rotate(String token) {
        RefreshToken stored = token == null ? null : repository.findForUpdateByTokenHash(sha256(token)).orElse(null);
        Instant now = Instant.now();
        if (stored == null || stored.getExpiresAt().isBefore(now)) {
            throw expired();
        }
        if (stored.getRevokedAt() != null) {
            log.warn("Bereits verwendetes Refresh-Token für Nutzer {} - alle Sitzungen beendet", stored.getUserId());
            repository.revokeAllOfUser(stored.getUserId(), now);
            throw expired();
        }
        stored.setRevokedAt(now);
        repository.save(stored);
        return new Rotation(stored.getUserId(), issue(stored.getUserId()));
    }

    /** Logout: ends every session of the token's owner (all devices); an unknown token is fine. */
    @Transactional
    public void revokeAllOfOwner(String token) {
        if (token == null) {
            return;
        }
        // Only a live token counts: an old, already used one must not sign anybody out.
        repository.findForUpdateByTokenHash(sha256(token))
                .filter(stored -> stored.getRevokedAt() == null)
                .ifPresent(stored -> repository.revokeAllOfUser(stored.getUserId(), Instant.now()));
    }

    @Transactional
    public void revokeAll(Long userId) {
        repository.revokeAllOfUser(userId, Instant.now());
    }

    @Transactional
    @Scheduled(cron = "0 30 3 * * *", zone = "Europe/Vienna")
    public void deleteExpired() {
        repository.deleteExpired(Instant.now().minus(Duration.ofDays(1)));
    }

    /** 401, so the clients end the session. */
    private static ResponseStatusException expired() {
        return new ResponseStatusException(HttpStatus.UNAUTHORIZED, "Sitzung abgelaufen. Bitte melde dich erneut an.");
    }

    static String sha256(String value) {
        try {
            return HexFormat.of().formatHex(MessageDigest.getInstance("SHA-256").digest(value.getBytes(StandardCharsets.UTF_8)));
        } catch (NoSuchAlgorithmException e) {
            throw new IllegalStateException(e);
        }
    }
}
