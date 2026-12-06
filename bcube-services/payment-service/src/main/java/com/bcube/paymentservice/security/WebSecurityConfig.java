package com.bcube.paymentservice.security;

import org.springframework.http.HttpMethod;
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
                .requestMatchers("/api/payments/webhook").permitAll()
                // Users get refunds only by cancelling (booking-service -> /internal/payments).
                .requestMatchers(HttpMethod.POST, "/api/payments/*/refund").hasRole("ADMIN");
    }
}
