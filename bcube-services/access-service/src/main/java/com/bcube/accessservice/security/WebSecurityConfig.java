package com.bcube.accessservice.security;

import com.bcube.security.AuthorizationRules;
import com.bcube.security.InternalKeyFilter;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

/**
 * access-service has no user-facing endpoints - every route under /api/access is a server-to-server
 * call from booking-service, authenticated by the shared X-Internal-Key (bcube-security's
 * InternalKeyFilter grants ROLE_INTERNAL), not by an end-user JWT. application.properties therefore
 * turns user JWTs off ({@code bcube.security.jwt-enabled=false}) and denies every path not listed
 * here ({@code bcube.security.deny-unmatched=true}).
 */
@Configuration
public class WebSecurityConfig {

    @Bean
    AuthorizationRules accessAuthorizationRules() {
        return auth -> auth
                .requestMatchers("/api/access/**").hasRole(InternalKeyFilter.ROLE);
    }
}
