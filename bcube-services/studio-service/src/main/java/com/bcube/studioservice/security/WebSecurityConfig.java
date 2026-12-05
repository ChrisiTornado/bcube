package com.bcube.studioservice.security;

import com.bcube.security.AuthorizationRules;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.http.HttpMethod;

/**
 * Studio-specific access rules. Everything else (JWT check, roles, public health/OpenAPI paths,
 * "authenticated by default") comes from the shared bcube-security library.
 */
@Configuration
public class WebSecurityConfig {

    @Bean
    AuthorizationRules studioAuthorizationRules() {
        return auth -> auth
                .requestMatchers(HttpMethod.GET, "/api/studios/**").permitAll()
                .requestMatchers("/api/admin/studios/**").hasRole("ADMIN");
    }
}
