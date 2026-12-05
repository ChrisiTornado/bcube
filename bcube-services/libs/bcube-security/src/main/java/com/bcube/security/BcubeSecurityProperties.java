package com.bcube.security;

import org.springframework.boot.context.properties.ConfigurationProperties;

import java.util.List;

/**
 * Settings of the shared security setup ({@code bcube.security.*}).
 *
 * @param jwtEnabled         whether this service accepts user JWTs at all (default true). Only a
 *                           purely internal service (access-service) turns it off. When it is on,
 *                           the service refuses to start without a way to check tokens.
 * @param jwkSetUri          where user-service publishes its public keys
 *                           ({@code http://user-service:8081/.well-known/jwks.json} in the cluster).
 *                           Fetched on the first token and cached, so a service starts even while
 *                           user-service is still down. user-service itself does not set it - it
 *                           checks tokens with its own public key directly.
 * @param internalServiceKey shared secret for server-to-server calls ({@code X-Internal-Key}). When
 *                           set, a valid key on {@code /internal/**} authenticates the caller with
 *                           {@code ROLE_INTERNAL}.
 * @param denyUnmatched      paths no rule mentions are denied instead of only requiring
 *                           authentication (default false). For internal-only services.
 * @param corsAllowedOrigins browser origins allowed to call this service cross-origin. Empty by
 *                           default: the frontend reaches every service same-origin (ng serve proxy,
 *                           nginx, Kubernetes Ingress), so no CORS headers are needed.
 */
@ConfigurationProperties("bcube.security")
public record BcubeSecurityProperties(Boolean jwtEnabled,
                                      String jwkSetUri,
                                      String internalServiceKey,
                                      boolean denyUnmatched,
                                      List<String> corsAllowedOrigins) {

    public BcubeSecurityProperties {
        jwtEnabled = jwtEnabled == null || jwtEnabled;
        corsAllowedOrigins = corsAllowedOrigins == null ? List.of() : List.copyOf(corsAllowedOrigins);
    }
}
