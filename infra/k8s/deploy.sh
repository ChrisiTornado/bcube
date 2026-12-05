#!/usr/bin/env bash
# Deploys a version of the app to the Hetzner cluster.
#
#   ./infra/k8s/deploy.sh sha-1a2b3c4      # image tag built by GitHub Actions (see the Actions run)
#
# Uses infra/k8s/cluster/kubeconfig unless KUBECONFIG is set. Safe to run again (kubectl apply).
set -euo pipefail

TAG=${1:?usage: deploy.sh <image-tag>, e.g. sha-1a2b3c4 (see GitHub Actions / ghcr.io packages)}
K8S=$(cd "$(dirname "$0")" && pwd)
export KUBECONFIG=${KUBECONFIG:-$K8S/cluster/kubeconfig}

echo "Deploying $TAG to $(kubectl config current-context)"
SEALED=$K8S/overlays/prod/sealed-secrets.yaml
[[ -f "$SEALED" ]] || { echo "missing $SEALED - see infra/README.md (Secrets)" >&2; exit 1; }

kubectl apply -f "$K8S/base/namespace.yaml"
kubectl apply -f "$SEALED"
kubectl kustomize "$K8S/overlays/prod" | sed "s/:IMAGE_TAG\$/:$TAG/" | kubectl apply -f -

for d in user-service studio-service booking-service access-service payment-service frontend; do
  kubectl -n bcube rollout status "deployment/$d" --timeout=6m
done
echo "Deployed $TAG -> https://bcube.at"
