package com.bcube.paymentservice.security;

import com.bcube.security.AuthorizationRules;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

/**
 * Payment-specific access rules. Everything else (JWT check, roles, public health/OpenAPI paths,
 * {@code /api/admin/**} = ADMIN, "authenticated by default") comes from the shared bcube-security
 * library.
 */
@Configuration
public class WebSecurityConfig {

    @Bean
    AuthorizationRules paymentAuthorizationRules() {
        return auth -> auth
                // Stripe calls this without a JWT; the request is verified by its Stripe signature.
                .requestMatchers("/api/payments/webhook").permitAll();
    }
}
