#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
vagrant ssh aarchtouS -c 'bash -s' <<'REMOTE'
set -euo pipefail
kubectl get nodes -o wide
kubectl get deployment,service,ingress -n apps
for app in app1 app2 app3; do kubectl rollout status -n apps deployment/$app --timeout=180s; done
test "$(kubectl get deployment app2 -n apps -o jsonpath='{.status.readyReplicas}')" = 3
for host in app1.com app2.com unknown.com; do
  case "$host" in app1.com) app=app1;; app2.com) app=app2;; *) app=app3;; esac
  curl -fsS --retry 10 --retry-delay 2 --retry-connrefused -H "Host: $host" http://192.168.56.110/ | grep -q "<h1>$app</h1>"
done
curl -fsS http://192.168.56.110/ | grep -q '<h1>app3</h1>'
echo '[PASS] Host routing, default app3 and three ready app2 replicas.'
REMOTE
# Also check access from the host rather than only from inside the VM.
for app in app1 app2; do
  curl -fsS --connect-timeout 5 -H "Host: $app.com" http://192.168.56.110/ | grep -q "<h1>$app</h1>"
done
curl -fsS --connect-timeout 5 http://192.168.56.110/ | grep -q '<h1>app3</h1>'
