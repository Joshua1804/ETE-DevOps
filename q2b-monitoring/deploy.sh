#!/usr/bin/env bash
# Deploys the monitoring stack; config files in ./config are the single source of truth.
set -euo pipefail
cd "$(dirname "$0")"; K="kubectl --context ${CTX:-docker-desktop}"
$K create namespace monitoring --dry-run=client -o yaml | $K apply -f -
$K -n monitoring create configmap prometheus-config --from-file=prometheus.yml=config/prometheus.yml --from-file=alert-rules.yml=config/alert-rules.yml --dry-run=client -o yaml | $K apply -f -
$K -n monitoring create configmap alertmanager-config --from-file=alertmanager.yml=config/alertmanager.yml --dry-run=client -o yaml | $K apply -f -
$K -n monitoring create configmap grafana-datasource --from-file=datasource.yml=config/grafana-datasource.yml --dry-run=client -o yaml | $K apply -f -
$K -n monitoring create configmap grafana-dashboards-provider --from-file=provider.yml=config/grafana-dashboards-provider.yml --dry-run=client -o yaml | $K apply -f -
$K -n monitoring create configmap grafana-dashboard --from-file=catsdogs.json=config/grafana-dashboard.json --dry-run=client -o yaml | $K apply -f -
$K apply -f k8s/monitoring.yaml
$K -n monitoring rollout status deploy/prometheus deploy/alertmanager deploy/grafana deploy/webhook-logger --timeout=180s
