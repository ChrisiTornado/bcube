#!/usr/bin/env bash
# Installs the cluster-wide building blocks, once per cluster (safe to run again for upgrades):
#   Traefik (+ Hetzner Load Balancer), cert-manager (+ Let's Encrypt issuer), CloudNativePG
#   (+ backup plugin), Sealed Secrets.
# Run with the Hetzner cluster's kubeconfig:  KUBECONFIG=infra/k8s/cluster/kubeconfig ./install-addons.sh
set -euo pipefail
cd "$(dirname "$0")"

# Versions in one place (helm search repo <name> shows newer ones).
TRAEFIK_CHART=43.1.0
CERT_MANAGER_CHART=v1.21.3
CNPG_CHART=0.29.2           # keep in step with infra/k8s/local-up.sh
BARMAN_PLUGIN_CHART=0.9.0
SEALED_SECRETS=v0.41.2      # same version as your kubeseal (kubeseal --version)

step() { printf '\n==> %s\n' "$*"; }

helm repo add traefik https://traefik.github.io/charts >/dev/null 2>&1 || true
helm repo add jetstack https://charts.jetstack.io >/dev/null 2>&1 || true
helm repo add cnpg https://cloudnative-pg.github.io/charts >/dev/null 2>&1 || true
helm repo update >/dev/null

step "Traefik + Hetzner Load Balancer"
helm upgrade --install traefik traefik/traefik --namespace traefik --create-namespace \
  --version "$TRAEFIK_CHART" --values traefik-values.yaml --wait

step "cert-manager + Let's Encrypt issuer"
helm upgrade --install cert-manager jetstack/cert-manager --namespace cert-manager --create-namespace \
  --version "$CERT_MANAGER_CHART" --set crds.enabled=true --wait
kubectl apply -f cluster-issuer.yaml

step "CloudNativePG (PostgreSQL operator) + Barman Cloud backup plugin"
helm upgrade --install cnpg cnpg/cloudnative-pg --namespace cnpg-system --create-namespace \
  --version "$CNPG_CHART" --wait
helm upgrade --install barman-cloud cnpg/plugin-barman-cloud --namespace cnpg-system \
  --version "$BARMAN_PLUGIN_CHART" --wait

step "Sealed Secrets"
kubectl apply -f "https://github.com/bitnami-labs/sealed-secrets/releases/download/$SEALED_SECRETS/controller.yaml"
kubectl -n kube-system rollout status deployment/sealed-secrets-controller --timeout=3m

step "Done. Load Balancer IP (point bcube.at and www.bcube.at here):"
for _ in $(seq 1 30); do
  ip=$(kubectl -n traefik get service traefik -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null || true)
  [[ -n "$ip" ]] && { echo "$ip"; exit 0; }
  sleep 5
done
echo "not assigned yet - check: kubectl -n traefik get service traefik"
