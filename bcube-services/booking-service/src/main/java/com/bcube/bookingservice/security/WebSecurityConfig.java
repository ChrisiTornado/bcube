package com.bcube.bookingservice.security;

import com.bcube.security.AuthorizationRules;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.http.HttpMethod;

/**
 * Booking-specific access rules. Everything else (JWT check, roles, public health/OpenAPI paths,
 * "authenticated by default") comes from the shared bcube-security library.
 */
@Configuration
public class WebSecurityConfig {

    @Bean
    AuthorizationRules bookingAuthorizationRules() {
        return auth -> auth
                // Anonymous occupancy of a studio for guests browsing the calendar.
                .requestMatchers(HttpMethod.GET, "/api/bookings/studio/*/slots").permitAll()
                .requestMatchers(HttpMethod.GET, "/api/bookings/rules").permitAll()
                .requestMatchers(HttpMethod.GET, "/api/bookings").hasRole("ADMIN")
                .requestMatchers("/api/bookings/incidents", "/api/bookings/incidents/**").hasRole("ADMIN")
                .requestMatchers(HttpMethod.DELETE, "/api/bookings/studio/*").hasRole("ADMIN")
                .requestMatchers(HttpMethod.PATCH, "/api/bookings/studio/*/smartlock").hasRole("ADMIN");
    }
}
