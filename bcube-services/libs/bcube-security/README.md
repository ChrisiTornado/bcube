# bcube-security

Shared security library for every bcube service. There is no API gateway: each service checks
tokens itself, and this library makes sure they all do it the same way. Adding the dependency is
enough - `BcubeSecurityAutoConfiguration` sets everything up.

## What it provides

| | |
| --- | --- |
| Security filter chain | stateless, no CSRF; `/error`, `/actuator/health/**`, OpenAPI are public; `/api/admin/**` needs `ROLE_ADMIN`; `/internal/**` needs `ROLE_INTERNAL`; then the service's `AuthorizationRules`; everything else needs a valid JWT |
| JWT check | RS256 against user-service's public keys from `bcube.security.jwk-set-uri`; issuer, audience and expiry per `BcubeJwt` |
| Roles | `roles` claim → `ROLE_*` (`RolesClaimAuthenticationConverter`) |
| `RequestingUser` | `userId` + admin flag from the token, `requireSelfOrAdmin(...)` |
| `RequestIdFilter` | `X-Request-Id` in MDC and response; `RequestIdFilter.propagate()` for outgoing `RestClient` calls |
| `InternalKeyFilter` | when `bcube.security.internal-service-key` is set: a valid `X-Internal-Key` header on `/internal/**` authenticates with `ROLE_INTERNAL` (ignored on every other path) |
| CORS | off unless `bcube.security.cors-allowed-origins` is set (the frontend calls every service same-origin) |

## Use in a service

```xml
<dependency>
    <groupId>com.bcube</groupId>
    <artifactId>bcube-security</artifactId>
</dependency>
```

```properties
bcube.security.jwk-set-uri=${JWT_JWK_SET_URI:http://localhost:8081/.well-known/jwks.json}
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

## Server-to-server calls

Endpoints that only other services call live under `/internal/**` (for example
`/internal/notifications`, `/internal/users/{id}`, `/internal/bookings/{id}/payment-status`,
`/internal/access`). The library requires `ROLE_INTERNAL` there, which only a valid
`X-Internal-Key` gives; user tokens, even ADMIN ones, are rejected. The Ingress only routes
`/api/**`, `/oauth2/**` and `/login/**`, so `/internal/**` is not reachable from outside.

## Tokens (RS256)

user-service signs tokens with its private RSA key (`JWT_PRIVATE_KEY`, only set there) and publishes
the public key at `/.well-known/jwks.json`. The other services set `bcube.security.jwk-set-uri` to
that URL (inside the cluster: `http://user-service:8081/.well-known/jwks.json`); the key set is
fetched on the first token and cached. `BcubeJwt` holds the contract both sides use: RS256,
issuer `bcube-user-service`, audience `bcube`, 30 s clock skew.

**Rotating the key:** generate a new key, deploy user-service with it and a new `JWT_KEY_ID`.
Tokens signed with the old key stop working, so users log in again (tokens live 1 hour anyway).
The services pick up the new key automatically: a token with an unknown `kid` makes them refetch
the key set.

## Tests

`libs/bcube-security-test` (test scope): `TestTokens` creates RS256 tokens like user-service's,
`TestJwtConfiguration` makes the service under test trust them - no running user-service needed.

```java
@TestConfiguration(proxyBeanMethods = false)
@Import(TestJwtConfiguration.class)
public class TestcontainersConfiguration { ... }

String admin = TestTokens.user(1L, "ADMIN");
String forged = TestTokens.signedWithForeignKey(1L, "ADMIN");
```
