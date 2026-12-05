package com.bcube.security;

import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.annotation.web.configurers.AuthorizeHttpRequestsConfigurer;

/**
 * A service's own access rules, added to the shared security filter chain between the common
 * public endpoints (health, error, OpenAPI) and the final {@code anyRequest().authenticated()}.
 * Every path a service does not mention here therefore needs a valid token.
 *
 * <pre>{@code
 * @Bean
 * AuthorizationRules studioRules() {
 *     return auth -> auth
 *             .requestMatchers(HttpMethod.GET, "/api/studios/**").permitAll()
 *             .requestMatchers("/api/admin/studios/**").hasRole("ADMIN");
 * }
 * }</pre>
 *
 * Do not call {@code anyRequest()} here - the shared chain adds it last.
 */
@FunctionalInterface
public interface AuthorizationRules {

    void configure(AuthorizeHttpRequestsConfigurer<HttpSecurity>.AuthorizationManagerRequestMatcherRegistry auth);
}
