#!/usr/bin/env bash
# Deploys a version of the app to a cluster.
#
#   ./infra/k8s/deploy.sh sha-1a2b3c4          # prod (https://bcube.at)
#   ./infra/k8s/deploy.sh sha-1a2b3c4 test     # test (https://test.bcube.at)
#
# The image tag is built by GitHub Actions (see the Actions run). Uses infra/k8s/cluster/kubeconfig
# (prod) or infra/k8s/cluster/kubeconfig-test (test) unless KUBECONFIG is set.
# Safe to run again (kubectl apply).
set -euo pipefail

TAG=${1:?usage: deploy.sh <image-tag> [prod|test], e.g. sha-1a2b3c4 (see GitHub Actions / ghcr.io packages)}
ENV=${2:-prod}
K8S=$(cd "$(dirname "$0")" && pwd)
case "$ENV" in
  prod) URL=https://bcube.at; DEFAULT_KUBECONFIG=$K8S/cluster/kubeconfig ;;
  test) URL=https://test.bcube.at; DEFAULT_KUBECONFIG=$K8S/cluster/kubeconfig-test ;;
  *) echo "unknown environment: $ENV (prod or test)" >&2; exit 1 ;;
esac
export KUBECONFIG=${KUBECONFIG:-$DEFAULT_KUBECONFIG}

echo "Deploying $TAG ($ENV) to $(kubectl config current-context)"
SEALED=$K8S/overlays/$ENV/sealed-secrets.yaml
[[ -f "$SEALED" ]] || { echo "missing $SEALED - see infra/README.md (Secrets)" >&2; exit 1; }

kubectl apply -f "$K8S/base/namespace.yaml"
kubectl apply -f "$SEALED"
kubectl kustomize "$K8S/overlays/$ENV" | sed "s/:IMAGE_TAG\$/:$TAG/" | kubectl apply -f -

for d in user-service studio-service booking-service access-service payment-service frontend; do
  kubectl -n bcube rollout status "deployment/$d" --timeout=6m
done
echo "Deployed $TAG -> $URL"
