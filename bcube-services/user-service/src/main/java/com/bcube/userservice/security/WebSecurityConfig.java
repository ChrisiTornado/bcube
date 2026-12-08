package com.bcube.userservice.security;

import com.bcube.security.AuthorizationRules;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.http.HttpMethod;
import org.springframework.security.authentication.AuthenticationManager;
import org.springframework.security.config.annotation.authentication.configuration.AuthenticationConfiguration;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.security.crypto.password.PasswordEncoder;

/**
 * User-specific access rules. The main filter chain (JWT check, roles, public health/OpenAPI
 * paths, {@code /api/admin/**} = ADMIN, "authenticated by default") comes from the shared
 * bcube-security library; Google sign-in has its own chain in {@link OAuth2LoginSecurityConfig}.
 */
@Configuration
public class WebSecurityConfig {

    @Bean
    public AuthenticationManager authenticationManager(
            AuthenticationConfiguration authenticationConfiguration
    ) throws Exception {
        return authenticationConfiguration.getAuthenticationManager();
    }

    @Bean
    public PasswordEncoder passwordEncoder() {
        return new BCryptPasswordEncoder();
    }

    @Bean
    AuthorizationRules userAuthorizationRules() {
        return auth -> auth
                // Signed in only: ends every session of the caller.
                .requestMatchers(HttpMethod.POST, "/api/auth/logout-all").authenticated()
                .requestMatchers("/api/auth/**").permitAll()
                // Public key set the other services check tokens with.
                .requestMatchers(HttpMethod.GET, JwksController.PATH).permitAll();
    }
}
