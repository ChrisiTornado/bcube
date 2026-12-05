package com.bcube.security;

import org.springframework.boot.context.properties.ConfigurationProperties;

import java.util.List;

/**
 * Settings of the shared security setup ({@code bcube.security.*}).
 *
 * @param jwtEnabled         whether this service accepts user JWTs at all (default true). Only a
 *                           purely internal service (access-service) turns it off. When it is on,
 *                           the service refuses to start without a way to check tokens.
 * @param jwtSecret          HMAC secret the user-service signs tokens with (HS256). Only needed while
 *                           tokens are HS256; with RS256 the services read the public keys from
 *                           user-service's JWKS endpoint instead.
 * @param internalServiceKey shared secret for server-to-server calls ({@code X-Internal-Key}). When
 *                           set, a valid key authenticates the caller with {@code ROLE_INTERNAL}.
 * @param denyUnmatched      paths no rule mentions are denied instead of only requiring
 *                           authentication (default false). For internal-only services.
 * @param corsAllowedOrigins browser origins allowed to call this service cross-origin. Empty by
 *                           default: the frontend reaches every service same-origin (ng serve proxy,
 *                           nginx, Kubernetes Ingress), so no CORS headers are needed.
 */
@ConfigurationProperties("bcube.security")
public record BcubeSecurityProperties(Boolean jwtEnabled,
                                      String jwtSecret,
                                      String internalServiceKey,
                                      boolean denyUnmatched,
                                      List<String> corsAllowedOrigins) {

    public BcubeSecurityProperties {
        jwtEnabled = jwtEnabled == null || jwtEnabled;
        corsAllowedOrigins = corsAllowedOrigins == null ? List.of() : List.copyOf(corsAllowedOrigins);
    }
}
