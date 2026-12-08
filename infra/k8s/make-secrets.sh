#!/usr/bin/env bash
# Turns a secrets.env file into the Kubernetes Secrets the app reads, printed as YAML.
#
#   ./make-secrets.sh overlays/local/secrets.env | kubectl apply -f -          # local (k3d)
#   ./make-secrets.sh --seal overlays/prod/secrets.env > overlays/prod/sealed-secrets.yaml
#
# --seal encrypts every Secret with the cluster's Sealed Secrets key (kubeseal must be able to
# reach the cluster). The sealed file is safe to commit: only that cluster can decrypt it.
set -euo pipefail

seal=false
if [[ "${1:-}" == "--seal" ]]; then seal=true; shift; fi
file=${1:?usage: make-secrets.sh [--seal] <secrets.env>}
[[ -f "$file" ]] || { echo "not found: $file" >&2; exit 1; }
NS=bcube

# Value of KEY in the file (last occurrence wins); empty if missing.
val() { grep -E "^$1=" "$file" | tail -n1 | cut -d= -f2- || true; }

require() {
  for k in "$@"; do
    [[ -n "$(val "$k")" ]] || { echo "$file: $k must not be empty" >&2; exit 1; }
  done
}
require INTERNAL_SERVICE_KEY JWT_PRIVATE_KEY ACCESS_AES_KEY \
  USER_DB_PASSWORD STUDIO_DB_PASSWORD BOOKING_DB_PASSWORD ACCESS_DB_PASSWORD PAYMENT_DB_PASSWORD

emit() { # emit <kubectl create secret args...>
  local yaml
  yaml=$(kubectl create secret "$@" -n "$NS" --dry-run=client -o yaml)
  echo "---"
  if $seal; then kubeseal --format yaml <<<"$yaml"; else echo "$yaml"; fi
}

# generic <name> KEY... : a Secret whose keys are the env var names (loaded with envFrom)
generic() {
  local name=$1; shift
  local args=()
  for k in "$@"; do args+=("--from-literal=$k=$(val "$k")"); done
  emit generic "$name" "${args[@]}"
}

# db <service> <PASSWORD_KEY> : the role's login, read by CloudNativePG and the service
db() {
  local role=${1//-/_}
  emit generic "$1-db" --type=kubernetes.io/basic-auth \
    --from-literal=username="$role" --from-literal=password="$(val "$2")"
}

generic bcube-internal INTERNAL_SERVICE_KEY
generic user-service-secrets JWT_PRIVATE_KEY JWT_KEY_ID GOOGLE_CLIENT_SECRET \
  SPRING_MAIL_USERNAME SPRING_MAIL_PASSWORD ADMIN_BOOTSTRAP_EMAIL ADMIN_BOOTSTRAP_PASSWORD INCIDENT_NOTIFY_EMAILS ALERT_NOTIFY_EMAILS \
  APPLE_PRIVATE_KEY
generic access-service-secrets ACCESS_AES_KEY NUKI_API_TOKEN
generic payment-service-secrets STRIPE_SECRET_KEY STRIPE_WEBHOOK_SECRET

db user-service USER_DB_PASSWORD
db studio-service STUDIO_DB_PASSWORD
db booking-service BOOKING_DB_PASSWORD
db access-service ACCESS_DB_PASSWORD
db payment-service PAYMENT_DB_PASSWORD

if [[ -n "$(val BACKUP_S3_ACCESS_KEY)" ]]; then
  # Keys as the backup ObjectStore (overlays/prod/backup.yaml) expects them.
  emit generic bcube-backup-s3 \
    --from-literal=ACCESS_KEY_ID="$(val BACKUP_S3_ACCESS_KEY)" \
    --from-literal=ACCESS_SECRET_KEY="$(val BACKUP_S3_SECRET_KEY)"
fi

if [[ -n "$(val GHCR_TOKEN)" ]]; then
  # Lets the cluster pull the private images from GitHub Container Registry.
  emit docker-registry ghcr-pull --docker-server=ghcr.io \
    --docker-username="$(val GHCR_USERNAME)" --docker-password="$(val GHCR_TOKEN)"
fi
