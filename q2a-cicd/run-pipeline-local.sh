#!/usr/bin/env bash
# Local dry-run of the Jenkinsfile stages against the docker-desktop cluster (no registry push).
# Usage: ./run-pipeline-local.sh <build-number>
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"; BUILD="${1:-1}"
TAG="${BUILD}-$(date +%s | tail -c 5)"; IMG="catsdogs:${TAG}"; CTX=docker-desktop; NS=catsdogs
stage(){ printf '\n===== [Stage] %s =====\n' "$1"; }
stage "Checkout";  echo "workspace: $ROOT"
stage "Build";     (cd "$ROOT/app" && npm ci --silent && docker build -q --build-arg APP_VERSION="$TAG" -t "$IMG" .)
stage "Test";      (cd "$ROOT/app" && npm test 2>&1 | grep -E '^# (tests|pass|fail)')
                   cid=$(docker run -d --rm -p 0:3000 "$IMG"); sleep 3
                   p=$(docker port "$cid" 3000 | head -1 | cut -d: -f2); curl -fsS "localhost:$p/healthz"; echo; docker stop "$cid" >/dev/null
stage "Publish Image"; echo "(local run) image $IMG loaded into cluster node instead of pushing to registry"
                   kind load docker-image "$IMG" --name desktop >/dev/null
stage "Deploy to Kubernetes"
kubectl --context $CTX -n $NS set image deployment/catsdogs catsdogs="$IMG"
kubectl --context $CTX -n $NS annotate deployment catsdogs kubernetes.io/change-cause="pipeline build #$BUILD -> $IMG" --overwrite >/dev/null
kubectl --context $CTX -n $NS rollout status deployment/catsdogs --timeout=180s
stage "Verify"
kubectl --context $CTX -n $NS get deploy catsdogs -o wide
kubectl --context $CTX -n $NS get pods -l app=catsdogs
kubectl --context $CTX -n $NS run "verify-$BUILD" --rm -i --restart=Never --image=catsdogs:1.0.0 --image-pull-policy=IfNotPresent --command -- wget -qO- http://catsdogs/api/info
echo; echo "PIPELINE SUCCESS: $IMG is live"
