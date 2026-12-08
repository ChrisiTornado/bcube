package com.bcube.security;

import com.bcube.security.i18n.MessageLanguageFilter;
import org.springframework.beans.factory.ObjectProvider;
import org.springframework.boot.autoconfigure.AutoConfiguration;
import org.springframework.boot.autoconfigure.condition.ConditionalOnMissingBean;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.boot.autoconfigure.condition.ConditionalOnWebApplication;
import org.springframework.boot.context.properties.EnableConfigurationProperties;
import org.springframework.boot.web.servlet.FilterRegistrationBean;
import org.springframework.context.annotation.Bean;
import org.springframework.core.Ordered;
import org.springframework.core.annotation.Order;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.annotation.web.configurers.AbstractHttpConfigurer;
import org.springframework.security.config.http.SessionCreationPolicy;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.security.oauth2.jwt.NimbusJwtDecoder;
import org.springframework.security.oauth2.server.resource.web.authentication.BearerTokenAuthenticationFilter;
import org.springframework.security.web.SecurityFilterChain;
import org.springframework.util.StringUtils;
import org.springframework.web.cors.CorsConfiguration;
import org.springframework.web.cors.UrlBasedCorsConfigurationSource;

import java.util.List;

/**
 * The one security setup every bcube service runs with. Each service is its own resource server -
 * there is no gateway in front that checks tokens - so this chain is the only check:
 * <ul>
 *     <li>stateless, no CSRF (bearer tokens, no cookies)</li>
 *     <li>public: {@code /error}, {@code /actuator/health/**} (Kubernetes probes), OpenAPI/Swagger
 *         (only served when springdoc is enabled, off in the docker profile)</li>
 *     <li>{@code /api/admin/**} needs {@code ROLE_ADMIN}</li>
 *     <li>{@code /internal/**} needs {@code ROLE_INTERNAL}: a valid {@code X-Internal-Key}
 *         ({@link InternalKeyFilter}, active when {@code bcube.security.internal-service-key} is set)</li>
 *     <li>then the service's own {@link AuthorizationRules}</li>
 *     <li>everything else needs a valid JWT ({@code anyRequest().authenticated()})</li>
 *     <li>optional CORS when {@code bcube.security.cors-allowed-origins} is set</li>
 * </ul>
 * A service that needs a separate chain for some paths (user-service's Google login) declares its
 * own {@link SecurityFilterChain} with a {@code securityMatcher} and a higher precedence; this one
 * runs last and matches everything else.
 */
@AutoConfiguration(beforeName = {
        "org.springframework.boot.security.autoconfigure.web.servlet.ServletWebSecurityAutoConfiguration",
        "org.springframework.boot.security.oauth2.server.resource.autoconfigure.OAuth2ResourceServerAutoConfiguration",
        "org.springframework.boot.security.oauth2.server.resource.autoconfigure.web.OAuth2ResourceServerWebSecurityAutoConfiguration"
})
@ConditionalOnWebApplication(type = ConditionalOnWebApplication.Type.SERVLET)
@EnableConfigurationProperties(BcubeSecurityProperties.class)
public class BcubeSecurityAutoConfiguration {

    /** Public on every service; health groups cover the Kubernetes liveness/readiness probes. */
    private static final String[] PUBLIC_PATHS = {
            "/error",
            "/actuator/health", "/actuator/health/**",
            "/v3/api-docs/**", "/swagger-ui/**", "/swagger-ui.html"
    };

    /** Always ADMIN only, in every service. */
    private static final String ADMIN_PATHS = "/api/admin/**";

    /** Always internal-key only, in every service. */
    private static final String INTERNAL_PATHS = InternalKeyFilter.PATH_PREFIX + "**";

    @Bean
    @Order(Ordered.LOWEST_PRECEDENCE - 100)
    SecurityFilterChain bcubeSecurityFilterChain(HttpSecurity http,
                                                 BcubeSecurityProperties properties,
                                                 ObjectProvider<AuthorizationRules> serviceRules,
                                                 ObjectProvider<JwtDecoder> jwtDecoder,
                                                 RolesClaimAuthenticationConverter authenticationConverter) {
        http
                .csrf(AbstractHttpConfigurer::disable)
                .sessionManagement(session -> session.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
                .authorizeHttpRequests(auth -> {
                    auth.requestMatchers(PUBLIC_PATHS).permitAll();
                    // What the API gateway used to enforce centrally. Listed before the service's
                    // rules, so a service cannot accidentally open an admin path (first match wins).
                    auth.requestMatchers(ADMIN_PATHS).hasRole("ADMIN");
                    // Server-to-server endpoints: only callers with the internal key. Never routed
                    // by the Ingress (it only routes /api/**), so unreachable from outside anyway.
                    auth.requestMatchers(INTERNAL_PATHS).hasRole(InternalKeyFilter.ROLE);
                    serviceRules.orderedStream().forEach(rules -> rules.configure(auth));
                    if (properties.denyUnmatched()) {
                        auth.anyRequest().denyAll();
                    } else {
                        auth.anyRequest().authenticated();
                    }
                });

        if (properties.jwtEnabled()) {
            if (jwtDecoder.getIfAvailable() == null) {
                // Fail fast: without a decoder every request would just be rejected at runtime.
                throw new IllegalStateException("bcube-security: no JWT decoder - set bcube.security.jwk-set-uri "
                        + "(user-service's /.well-known/jwks.json), or bcube.security.jwt-enabled=false for a "
                        + "service without user tokens");
            }
            http.oauth2ResourceServer(oauth -> oauth
                    .jwt(jwt -> jwt.jwtAuthenticationConverter(authenticationConverter)));
        }

        if (StringUtils.hasText(properties.internalServiceKey())) {
            // Not a bean on purpose: a Filter bean would also be registered as a plain servlet
            // filter and run a second time outside the security chain.
            http.addFilterBefore(new InternalKeyFilter(properties.internalServiceKey()), BearerTokenAuthenticationFilter.class);
        }

        if (properties.corsAllowedOrigins().isEmpty()) {
            http.cors(AbstractHttpConfigurer::disable);
        } else {
            http.cors(cors -> cors.configurationSource(corsSource(properties.corsAllowedOrigins())));
        }
        return http.build();
    }

    /**
     * RS256 tokens checked against user-service's public keys (JWKS). Only user-service holds the
     * private key, so no other service can mint tokens. The key set is fetched on the first token
     * and cached; a token with an unknown key ID triggers a refetch, which is what makes key
     * rotation work. Issuer, audience and expiry are checked by {@link BcubeJwt#validator()}.
     */
    @Bean
    @ConditionalOnMissingBean(JwtDecoder.class)
    @ConditionalOnProperty("bcube.security.jwk-set-uri")
    JwtDecoder jwkSetJwtDecoder(BcubeSecurityProperties properties) {
        NimbusJwtDecoder decoder = NimbusJwtDecoder.withJwkSetUri(properties.jwkSetUri())
                .jwsAlgorithm(BcubeJwt.ALGORITHM)
                .build();
        decoder.setJwtValidator(BcubeJwt.validator());
        return decoder;
    }

    @Bean
    @ConditionalOnMissingBean
    RolesClaimAuthenticationConverter rolesClaimAuthenticationConverter() {
        return new RolesClaimAuthenticationConverter();
    }

    /**
     * Where admin actions are recorded: user-service's {@code /internal/audit} ({@code bcube.audit.url},
     * with the internal key). user-service itself replaces this with a sink that writes its table.
     * Without a URL the events are only logged.
     */
    @Bean
    @ConditionalOnMissingBean(AuditSink.class)
    AuditSink httpAuditSink(BcubeSecurityProperties properties,
                            @org.springframework.beans.factory.annotation.Value("${bcube.audit.url:}") String url) {
        if (!StringUtils.hasText(url) || !StringUtils.hasText(properties.internalServiceKey())) {
            return event -> { };
        }
        org.springframework.http.client.SimpleClientHttpRequestFactory timeouts = new org.springframework.http.client.SimpleClientHttpRequestFactory();
        timeouts.setConnectTimeout(java.time.Duration.ofSeconds(3));
        timeouts.setReadTimeout(java.time.Duration.ofSeconds(5));
        return new HttpAuditSink(org.springframework.web.client.RestClient.builder().requestFactory(timeouts).build(),
                url, properties.internalServiceKey());
    }

    @Bean
    @ConditionalOnMissingBean
    AuditLog auditLog(AuditSink sink) {
        return new AuditLog(sink);
    }

    /** Runs before Spring Security's filter, so 401/403 responses carry the X-Request-Id too. */
    @Bean
    FilterRegistrationBean<RequestIdFilter> requestIdFilter() {
        FilterRegistrationBean<RequestIdFilter> registration = new FilterRegistrationBean<>(new RequestIdFilter());
        registration.setOrder(Ordered.HIGHEST_PRECEDENCE);
        return registration;
    }

    /** English messages for clients that ask for them (Accept-Language: en). */
    @Bean
    FilterRegistrationBean<MessageLanguageFilter> messageLanguageFilter() {
        FilterRegistrationBean<MessageLanguageFilter> registration = new FilterRegistrationBean<>(new MessageLanguageFilter());
        registration.setOrder(Ordered.HIGHEST_PRECEDENCE + 1);
        return registration;
    }

    private static UrlBasedCorsConfigurationSource corsSource(List<String> allowedOrigins) {
        CorsConfiguration config = new CorsConfiguration();
        config.setAllowedOrigins(allowedOrigins);
        config.setAllowedMethods(List.of("GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS"));
        config.setAllowedHeaders(List.of("*"));
        config.setAllowCredentials(true);
        UrlBasedCorsConfigurationSource source = new UrlBasedCorsConfigurationSource();
        source.registerCorsConfiguration("/**", config);
        return source;
    }
}
