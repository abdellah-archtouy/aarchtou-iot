#!/bin/bash
set -euo pipefail
source "$(dirname "$0")/common.sh"
expected=${1:-v1}
case "$expected" in v1|v2) ;; *) echo 'Usage: check.sh [v1|v2]' >&2; exit 1;; esac
kubectl get namespaces argocd dev
kubectl get application playground -n argocd >/dev/null
kubectl annotate application playground -n argocd argocd.argoproj.io/refresh=hard --overwrite
for attempt in $(seq 1 90); do
  state=$(kubectl get application playground -n argocd -o jsonpath='{.status.sync.status}:{.status.health.status}')
  image=$(kubectl get deployment playground -n dev -o jsonpath='{.spec.template.spec.containers[0].image}' 2>/dev/null || true)
  if [ "$state" = Synced:Healthy ] && [ "$image" = "wil42/playground:$expected" ]; then break; fi
  sleep 2
done
test "$state" = Synced:Healthy
test "$image" = "wil42/playground:$expected"
kubectl rollout status deployment/playground -n dev --timeout=180s
curl -fsS --retry 10 --retry-delay 2 --retry-connrefused http://localhost:8888/ | python3 -c 'import json,sys; data=json.load(sys.stdin); assert data["message"]==sys.argv[1],data; print(data)' "$expected"
kubectl get application playground -n argocd
kubectl get pods -n dev
echo "[PASS] Argo CD synchronized and serving $expected."
