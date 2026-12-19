#!/usr/bin/env bash
# Sets up the existing server named in overlays/prod/secrets.env (SERVER_IP): installs k3s (if it isn't there yet), fetches the
# kubeconfig and installs the add-ons. Needs SSH access as root, kubectl and helm. Safe to run again.
#   ./infra/k8s/cluster/setup-server.sh
set -euo pipefail
cd "$(dirname "$0")"

K3S_VERSION=v1.34.13+k3s1

fail() { echo "$*" >&2; exit 1; }

SECRETS=../overlays/prod/secrets.env
[[ -f "$SECRETS" ]] || fail "missing infra/k8s/overlays/prod/secrets.env (copy infra/k8s/secrets.env.example)"
val() { grep -E "^$1=" "$SECRETS" | tail -n1 | cut -d= -f2- || true; }
SERVER_IP=$(val SERVER_IP)
[[ "$SERVER_IP" =~ ^([0-9]{1,3}\.){3}[0-9]{1,3}$ ]] || fail "enter SERVER_IP in infra/k8s/overlays/prod/secrets.env"
[[ -n "$(val LETSENCRYPT_EMAIL)" ]] || fail "enter LETSENCRYPT_EMAIL in infra/k8s/overlays/prod/secrets.env"
for tool in ssh kubectl helm; do command -v "$tool" >/dev/null || fail "$tool is not installed"; done

echo "==> Checking root@$SERVER_IP"
state=$(ssh "root@$SERVER_IP" '
  if command -v k3s >/dev/null; then
    if [ -f /var/lib/rancher/k3s/server/manifests/traefik.yaml ]; then echo bundled-traefik; else echo ready; fi
  elif [ -n "$(ss -tlnH "( sport = :80 or sport = :443 )")" ]; then echo ports-busy
  else echo empty; fi')

case "$state" in
  ready) echo "k3s is already installed" ;;
  empty)
    echo "==> Installing k3s $K3S_VERSION"
    # --disable traefik: install-addons.sh installs our own. k3s's load balancer stays on.
    ssh "root@$SERVER_IP" "set -o pipefail; curl -sfL https://get.k3s.io | INSTALL_K3S_VERSION=$K3S_VERSION sh -s - --disable traefik --tls-san $SERVER_IP"
    ;;
  ports-busy) fail "something already listens on port 80 or 443 (ssh root@$SERVER_IP ss -tlnp). Stop it, then run this again." ;;
  bundled-traefik) fail "k3s runs its own Traefik, which would clash with ours. Nothing was changed." ;;
  *) fail "unexpected answer from the server: $state" ;;
esac

echo "==> Fetching the kubeconfig"
config=$(ssh "root@$SERVER_IP" cat /etc/rancher/k3s/k3s.yaml)
(umask 077 && printf '%s\n' "${config//127.0.0.1/$SERVER_IP}" > kubeconfig)
chmod 600 kubeconfig
export KUBECONFIG=$PWD/kubeconfig
kubectl wait node --all --for=condition=Ready --timeout=3m

./install-addons.sh
