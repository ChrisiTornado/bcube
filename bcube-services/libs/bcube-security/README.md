# bcube-security

Shared security library for every bcube service. There is no API gateway: each service checks
tokens itself, and this library makes sure they all do it the same way. Adding the dependency is
enough - `BcubeSecurityAutoConfiguration` sets everything up.

## What it provides

| | |
| --- | --- |
| Security filter chain | stateless, no CSRF; `/error`, `/actuator/health/**`, OpenAPI are public; then the service's `AuthorizationRules`; everything else needs a valid JWT |
| JWT check | HS256 with `bcube.security.jwt-secret` (until RS256: then `spring.security.oauth2.resourceserver.jwt.jwk-set-uri`) |
| Roles | `roles` claim → `ROLE_*` (`RolesClaimAuthenticationConverter`) |
| `RequestingUser` | `userId` + admin flag from the token, `requireSelfOrAdmin(...)` |
| `RequestIdFilter` | `X-Request-Id` in MDC and response; `RequestIdFilter.propagate()` for outgoing `RestClient` calls |
| `InternalKeyFilter` | when `bcube.security.internal-service-key` is set: a valid `X-Internal-Key` header authenticates with `ROLE_INTERNAL` |
| CORS | off unless `bcube.security.cors-allowed-origins` is set (the frontend calls every service same-origin) |

## Use in a service

```xml
<dependency>
    <groupId>com.bcube</groupId>
    <artifactId>bcube-security</artifactId>
</dependency>
```

```properties
bcube.security.jwt-secret=${JWT_SECRET}
# optional
bcube.security.internal-service-key=${INTERNAL_SERVICE_KEY}
```

```java
@Bean
AuthorizationRules studioAuthorizationRules() {
    return auth -> auth
            .requestMatchers(HttpMethod.GET, "/api/studios/**").permitAll()
            .requestMatchers("/api/admin/studios/**").hasRole("ADMIN");
}
```

Do not call `anyRequest()` in the rules - the shared chain adds `anyRequest().authenticated()` last,
so every path a service does not mention is closed.
