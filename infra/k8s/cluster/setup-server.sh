#!/usr/bin/env bash
# Sets up the existing server of an environment: installs k3s (if it isn't there yet), fetches the
# kubeconfig and installs the add-ons. Safe to run again.
#   ./infra/k8s/cluster/setup-server.sh        # prod
#   ./infra/k8s/cluster/setup-server.sh test
# Reads SERVER_IP, SSH_USER and LETSENCRYPT_EMAIL from overlays/<env>/secrets.env. Needs SSH access
# with a key (root, or a user with sudo - it asks for the sudo password), kubectl and helm.
set -euo pipefail
cd "$(dirname "$0")"

K3S_VERSION=v1.34.13+k3s1

fail() { echo "$*" >&2; exit 1; }

ENV=${1:-prod}
case "$ENV" in
  prod) export KUBECONFIG=$PWD/kubeconfig ;;
  test) export KUBECONFIG=$PWD/kubeconfig-test ;;
  *) fail "usage: setup-server.sh [prod|test]" ;;
esac

SECRETS=../overlays/$ENV/secrets.env
[[ -f "$SECRETS" ]] || fail "missing infra/k8s/overlays/$ENV/secrets.env (copy infra/k8s/secrets.env.example)"
val() { grep -E "^$1=" "$SECRETS" | tail -n1 | cut -d= -f2- || true; }
SERVER_IP=$(val SERVER_IP)
SSH_USER=$(val SSH_USER)
[[ "$SERVER_IP" =~ ^([0-9]{1,3}\.){3}[0-9]{1,3}$ ]] || fail "enter SERVER_IP in $SECRETS"
[[ -n "$(val LETSENCRYPT_EMAIL)" ]] || fail "enter LETSENCRYPT_EMAIL in $SECRETS"
for tool in ssh kubectl helm; do command -v "$tool" >/dev/null || fail "$tool is not installed"; done
server=${SSH_USER:-root}@$SERVER_IP

# Runs on the server as root. It leaves a copy of the kubeconfig that only the SSH user can read.
remote=$(cat <<REMOTE
set -euo pipefail
if command -v k3s >/dev/null; then
  if [ -f /var/lib/rancher/k3s/server/manifests/traefik.yaml ]; then exit 12; fi
  echo "k3s is already installed"
else
  if [ -n "\$(ss -tlnH '( sport = :80 or sport = :443 )')" ]; then exit 11; fi
  # --disable traefik: install-addons.sh installs our own. k3s's load balancer stays on.
  curl -sfL https://get.k3s.io | INSTALL_K3S_VERSION=$K3S_VERSION sh -s - --disable traefik --tls-san $SERVER_IP
fi
user=\${SUDO_USER:-root}
install -m 600 -o "\$user" /etc/rancher/k3s/k3s.yaml "\$(getent passwd "\$user" | cut -d: -f6)/.bcube-kubeconfig"
REMOTE
)

echo "==> Setting up $server"
encoded=$(printf '%s' "$remote" | base64 | tr -d '\n')
# -t so sudo can ask for its password
code=0
ssh -t "$server" "f=\$(mktemp); echo $encoded | base64 -d > \$f; if [ \$(id -u) = 0 ]; then bash \$f; else sudo bash \$f; fi; rc=\$?; rm -f \$f; exit \$rc" || code=$?
case "$code" in
  0) ;;
  11) fail "something already listens on port 80 or 443 (ssh $server ss -tlnp). Stop it, then run this again." ;;
  12) fail "k3s runs its own Traefik, which would clash with ours. Nothing was changed." ;;
  *) fail "setup on the server failed (exit code $code)" ;;
esac

echo "==> Fetching the kubeconfig"
config=$(ssh "$server" 'cat ~/.bcube-kubeconfig && rm ~/.bcube-kubeconfig')
(umask 077 && printf '%s\n' "${config//127.0.0.1/$SERVER_IP}" > "$KUBECONFIG")
chmod 600 "$KUBECONFIG"
kubectl wait node --all --for=condition=Ready --timeout=3m || fail "cannot reach the cluster: is port 6443 open for your IP in the server's firewall?"

./install-addons.sh "$ENV"
