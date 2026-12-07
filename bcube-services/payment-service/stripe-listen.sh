#!/usr/bin/env bash
# Forwards Stripe test-mode webhooks to the local payment-service, which only confirms paid
# bookings through them. Started by IntelliJ's "bcube-services" compound (run configuration
# "Stripe webhooks"); see README.md, "Stripe webhooks locally".
#
#   ./stripe-listen.sh            payment-service started from the IDE (localhost:8085)
#   ./stripe-listen.sh --docker   payment-service in the Docker stack (through localhost:4200)
set -euo pipefail
cd "$(dirname "$0")"
# IntelliJ started from the Dock gets a short PATH without Homebrew.
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"

target="localhost:8085"
[[ "${1:-}" == "--docker" ]] && target="localhost:4200"

command -v stripe >/dev/null || { echo "Stripe CLI missing: brew install stripe/stripe-cli/stripe" >&2; exit 1; }

# The project's one .env at the repo root.
env_file="../../.env"
env_value() { grep -E "^$1=" "$env_file" 2>/dev/null | head -1 | cut -d= -f2- || true; }
key=$(env_value STRIPE_SECRET_KEY)
if [[ "$key" != sk_test_* ]]; then
  echo "STRIPE_SECRET_KEY in the root .env must be a Stripe test key (sk_test_...)." >&2
  exit 1
fi

# The CLI signs forwarded events with its own secret (the same every time on this machine).
if [[ "$(env_value STRIPE_WEBHOOK_SECRET)" != "$(stripe listen --api-key "$key" --print-secret)" ]]; then
  echo "Warning: STRIPE_WEBHOOK_SECRET in the root .env is not this CLI's secret; payment-service" >&2
  echo "will reject the events. Set it to the output of 'stripe listen --print-secret' and restart it." >&2
fi

# exec: stopping the run configuration stops the CLI too.
exec stripe listen --api-key "$key" \
  --events payment_intent.succeeded,payment_intent.payment_failed \
  --forward-to "$target/api/payments/webhook"
