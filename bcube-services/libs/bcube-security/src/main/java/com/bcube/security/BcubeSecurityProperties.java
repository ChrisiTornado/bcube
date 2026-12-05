package com.bcube.security;

import org.springframework.boot.context.properties.ConfigurationProperties;

import java.util.List;

/**
 * Settings of the shared security setup ({@code bcube.security.*}).
 *
 * @param jwtSecret          HMAC secret the user-service signs tokens with (HS256). Only needed while
 *                           tokens are HS256; with RS256 the services read the public keys from
 *                           user-service's JWKS endpoint instead.
 * @param internalServiceKey shared secret for server-to-server calls ({@code X-Internal-Key}). When
 *                           set, a valid key authenticates the caller with {@code ROLE_INTERNAL}.
 * @param corsAllowedOrigins browser origins allowed to call this service cross-origin. Empty by
 *                           default: the frontend reaches every service same-origin (ng serve proxy,
 *                           nginx, Kubernetes Ingress), so no CORS headers are needed.
 */
@ConfigurationProperties("bcube.security")
public record BcubeSecurityProperties(String jwtSecret, String internalServiceKey, List<String> corsAllowedOrigins) {

    public BcubeSecurityProperties {
        corsAllowedOrigins = corsAllowedOrigins == null ? List.of() : List.copyOf(corsAllowedOrigins);
    }
}
