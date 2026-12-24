#!/usr/bin/env bash
# Installs or updates Grafana Cloud monitoring in the namespace "monitoring".
#
#   read -rs GRAFANA_TOKEN && export GRAFANA_TOKEN
#   KUBECONFIG=$PWD/infra/k8s/cluster/kubeconfig-test ./infra/k8s/cluster/install-monitoring.sh bcube-test
#
# The argument is the cluster's name in Grafana. Remove with: helm uninstall grafana-cloud -n monitoring
set -euo pipefail

NAME=${1:?usage: install-monitoring.sh <cluster-name>, e.g. bcube-test}
: "${KUBECONFIG:?set KUBECONFIG to the server to monitor}"
: "${GRAFANA_TOKEN:?set GRAFANA_TOKEN (Grafana Cloud access policy token)}"

helm upgrade --install grafana-cloud k8s-monitoring \
  --repo https://grafana.github.io/helm-charts --version "${CHART_VERSION:-4.6.4}" \
  --namespace monitoring --create-namespace \
  --values "$(dirname "$0")/monitoring-values.yaml" \
  --set "cluster.name=$NAME" \
  --set-string "destinations.metrics.auth.password=$GRAFANA_TOKEN" \
  --set-string "destinations.logs.auth.password=$GRAFANA_TOKEN"
