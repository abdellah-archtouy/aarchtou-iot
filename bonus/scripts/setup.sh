#!/bin/bash
set -euo pipefail
source "$(dirname "$0")/../../p3/scripts/common.sh"
kubectl get namespace argocd >/dev/null || { echo 'Run Part 3 setup first.' >&2; exit 1; }
kubectl create namespace gitlab --dry-run=client -o yaml | kubectl apply -f -
if ! kubectl get secret gitlab-root -n gitlab >/dev/null 2>&1; then
  python3 - "$IOT_ROOT/.local/gitlab-root-password" <<'PY'
import pathlib,secrets,sys,os
p=pathlib.Path(sys.argv[1]); p.write_text(secrets.token_urlsafe(24)); os.chmod(p,0o600)
PY
  kubectl create secret generic gitlab-root -n gitlab --from-file="password=$IOT_ROOT/.local/gitlab-root-password"
fi
kubectl apply -f "$IOT_ROOT/bonus/confs/gitlab.yaml"
echo 'Waiting for GitLab initialization (the first startup can take 10–30 minutes).'
kubectl rollout status statefulset/gitlab -n gitlab --timeout=1800s
bash "$IOT_ROOT/bonus/scripts/configure.sh"
echo 'GitLab is available at http://localhost:8081 (username root).'
echo 'Retrieve its password with: bash bonus/scripts/password.sh'
