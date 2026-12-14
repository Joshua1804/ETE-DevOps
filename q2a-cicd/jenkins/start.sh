#!/usr/bin/env bash
# Generates a kubeconfig that reaches the docker-desktop (kind) control-plane over the "kind" docker network, then starts Jenkins.
set -euo pipefail; cd "$(dirname "$0")"
kubectl --context docker-desktop config view --raw --minify \
 | sed -E 's#server: https://[^ ]+#server: https://desktop-control-plane:6443#' \
 | grep -v certificate-authority-data > kubeconfig.generated
sed -i.bak 's#^    server:#    insecure-skip-tls-verify: true\n    server:#' kubeconfig.generated && rm -f kubeconfig.generated.bak
docker compose up -d --build
