# user-service

Registration, login (local and Google OAuth2), JWT issuing, password reset, user management and e-mail notifications.

| | |
| --- | --- |
| Port | `8081` |
| Database | PostgreSQL `bcube_user_service` (local dev: `localhost:5432`, one Postgres container `bcube-db` from `bcube-services/docker-compose.yml`) |
| Calls | payment-service (welcome voucher on registration), booking-service (open bookings before a user is deleted). |
| Called by | the frontend (routed by the Ingress / dev proxy: `/api/auth`, `/api/users`, `/api/admin/users`, `/oauth2`, `/login`); booking- and payment-service call `/internal/notifications` and `/internal/users/{id}` with the internal key. |

## Authentication

Issues the RS256 JWTs every other service validates (signing key `JWT_PRIVATE_KEY`, public keys at `/.well-known/jwks.json`). `/api/auth/**` is public; `/api/admin/**` needs `ROLE_ADMIN`; `/internal/**` (notifications, user lookup for services) needs `X-Internal-Key`. Login and the reset flow are rate limited per e-mail (429).
The token check itself comes from the shared [`bcube-security`](../libs/bcube-security/README.md) library.

## Configuration

All values come from the project's one `.env` at the repo root (template: `.env.example`; see the root
README). Locally the service loads it itself; in Docker, `docker-compose.yml` passes user-service only these:

`GOOGLE_CLIENT_SECRET`, `SPRING_MAIL_USERNAME`, `SPRING_MAIL_PASSWORD`, `ADMIN_BOOTSTRAP_EMAIL`/`ADMIN_BOOTSTRAP_PASSWORD` (optional), `OAUTH_REDIRECT_URI`, `OAUTH_APP_REDIRECT_URI` (optional, default `at.bcube.app://oauth-callback`: where Google sign-in returns when the mobile app started it with `/oauth2/authorization/google?client=app`), `FRONTEND_URL`, `PAYMENT_SERVICE_BASE_URL`, `BOOKING_SERVICE_BASE_URL`

Spring profile `docker` (used in containers) switches to the datasource and service URLs passed in
by `docker-compose.yml` and turns on JSON logging; OpenAPI is off there unless `OPENAPI_ENABLED=true`.

## Run

```bash
cd bcube-services && docker compose up -d      # databases
./mvnw -pl user-service -am install -DskipTests      # once, builds bcube-security too
./mvnw -pl user-service spring-boot:run              # or start it from the IDE
```

OpenAPI: `http://localhost:8081/v3/api-docs`, Swagger UI at `/swagger-ui.html`.
Health: `/actuator/health`. Every response carries an `X-Request-Id` that also appears in the logs.

## Test

```bash
cd bcube-services && ./mvnw -pl user-service -am verify
```

Tests start a throwaway Postgres 17 with Testcontainers (Docker must be running) and use the
dummy secrets from `src/test/resources/application-test.properties`; no local database or `.env` is needed.

## Notes

Consent and address: registration needs `acceptTerms`, `confirmAdult` and the address (`street`, `plz`,
`city`, `country`; also required by `PUT /api/users/me`, printed on invoices); the version (`bcube.legal.terms-version`,
env `BCUBE_LEGAL_TERMS_VERSION`) and both times are stored. Raising the version makes `termsAccepted`
false in the sign-in and `/api/users/{id}` answers until `POST /api/users/me/terms`.

`profileComplete` in the sign-in answers is false while name, phone or address are missing (Google
sign-ups, accounts from before the address): the apps ask for them first.

Settings: `PUT /api/users/me/preferences` (reminder email). `POST /api/auth/logout` ends every session of
the account (all devices).

Audit log: every service sends admin changes to `POST /internal/audit` (shared lib `AuditLog`);
admins read them at `GET /api/admin/audit`.

The password reset is three steps: `reset-password` (mails a code), `verify-code` (returns a single-use `resetToken`), `change-password` (needs e-mail + token).

