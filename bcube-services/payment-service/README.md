# payment-service

Stripe payments, webhooks, vouchers, invoices (PDF) and payment history.

| | |
| --- | --- |
| Port | `8085` |
| Database | PostgreSQL `bcube_payment_service` (local dev: `localhost:5432`, one Postgres container `bcube-db` from `bcube-services/docker-compose.yml`) |
| Calls | booking-service (payment-status callback), user-service (user lookups, notifications), Stripe. |
| Called by | the frontend (routed by the Ingress / dev proxy: `/api/payments`, `/api/admin/payments`); Stripe calls `POST /api/payments/webhook`. |

## Authentication

JWT validated in this service; `/api/admin/payments/vouchers/**` needs `ROLE_ADMIN`. The webhook is public but verifies Stripe's signature; calls to booking-service's and user-service's `/internal/**` endpoints use `X-Internal-Key`.
The token check itself comes from the shared [`bcube-security`](../libs/bcube-security/README.md) library.

## Configuration

Shared values (`INTERNAL_SERVICE_KEY`, DB credentials) come from `bcube-services/.env`
(local) or the root `.env` (Docker) - see the root README. Service-specific values go into
`bcube-services/payment-service/.env` (template: `.env.example`):

`STRIPE_SECRET_KEY`, `STRIPE_WEBHOOK_SECRET`, `USER_SERVICE_BASE_URL`, `BOOKING_SERVICE_BASE_URL`, `NOTIFICATION_SERVICE_BASE_URL`

Spring profile `docker` (used in containers) switches to the datasource and service URLs passed in
by `docker-compose.yml` and turns on JSON logging; OpenAPI is off there unless `OPENAPI_ENABLED=true`.

## Run

```bash
cd bcube-services && docker compose up -d      # databases
./mvnw -pl payment-service -am install -DskipTests      # once, builds bcube-security too
./mvnw -pl payment-service spring-boot:run              # or start it from the IDE
```

OpenAPI: `http://localhost:8085/v3/api-docs`, Swagger UI at `/swagger-ui.html`.
Health: `/actuator/health`. Every response carries an `X-Request-Id` that also appears in the logs.

## Stripe webhooks locally

Paid bookings are only confirmed through Stripe's webhook (`payment_intent.succeeded` /
`payment_intent.payment_failed`); without it they stay `PENDING`. Locally the Stripe CLI
(`brew install stripe/stripe-cli/stripe`) forwards them with `./stripe-listen.sh`:

- **IntelliJ:** the shared run configuration **Stripe webhooks** (`bcube-services/.run/`) runs the
  script; add it to your compound with the services (Run → Edit Configurations → the compound →
  +). Stopping the compound stops the CLI.
- **Docker stack:** `./stripe-listen.sh --docker` (forwards through the frontend on `:4200`).

Once per machine: put the CLI's signing secret into `.env` as `STRIPE_WEBHOOK_SECRET` and restart
the service. It stays the same for your machine and Stripe account; the script warns when they
differ.

```bash
stripe listen --api-key "$(grep ^STRIPE_SECRET_KEY= .env | cut -d= -f2-)" --print-secret
```

The script only runs with a test key (`sk_test_...`). Started from the IDE, the service reads this
`.env` itself (`spring.config.import` in `application.properties`). A payment-service in the IDE
takes host port 8085 even while the Docker one runs; a `400` "Ungültige Webhook-Signatur" means
the instance that answered has a different secret. Test card: `4242 4242 4242 4242`, any future
date, any CVC.

## Test

```bash
cd bcube-services && ./mvnw -pl payment-service -am verify
```

Tests start a throwaway Postgres 17 with Testcontainers (Docker must be running) and use the
dummy secrets from `src/test/resources/application-test.properties`; no local database or `.env` is needed.

## Notes

Test or live mode is decided purely by which Stripe keys are configured.

