#!/bin/bash
set -euo pipefail
source "$(dirname "$0")/../../p3/scripts/common.sh"
kubectl get namespace gitlab
kubectl rollout status statefulset/gitlab -n gitlab --timeout=1800s
curl -fsS http://localhost:8081/-/readiness >/dev/null
repo=$(kubectl get application playground -n argocd -o jsonpath='{.spec.source.repoURL}')
test "$repo" = http://gitlab.gitlab.svc.cluster.local:8080/root/aarchtou-iot.git
# Check that unauthenticated Git clients can discover the public local repository.
curl -fsS 'http://localhost:8081/root/aarchtou-iot.git/info/refs?service=git-upload-pack' | grep -aq 'git-upload-pack'
bash "$IOT_ROOT/p3/scripts/check.sh" "${1:-v1}"
echo '[PASS] Local GitLab, public repository and GitLab-driven Argo CD deployment.'
