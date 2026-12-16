#!/bin/bash
set -euo pipefail
source "$(dirname "$0")/common.sh"
command -v k3d >/dev/null || { echo 'Run p3/scripts/install.sh first.' >&2; exit 1; }
docker info >/dev/null
if ! k3d cluster list -o json | python3 -c 'import json,sys; sys.exit(0 if any(c["name"]=="iot" for c in json.load(sys.stdin)) else 1)'; then
  k3d cluster create --config "$IOT_ROOT/p3/confs/cluster.yaml"
else
  # Cleanup stops the cluster while retaining its volumes; restart it here.
  k3d cluster start iot --timeout 180s
fi
k3d kubeconfig get iot > "$KUBECONFIG"
chmod 600 "$KUBECONFIG"
kubectl wait --for=condition=Ready nodes --all --timeout=180s
# Wil's provided image is AMD64. Import it on ARM to avoid platform selection
# rejecting its single-architecture manifest. Docker must support AMD64 emulation.
case "$(uname -m)" in arm64|aarch64)
  for version in v1 v2; do
    docker pull --platform linux/amd64 "wil42/playground:$version"
    k3d image import "wil42/playground:$version" -c iot
  done
esac
for namespace in argocd dev; do
  kubectl create namespace "$namespace" --dry-run=client -o yaml | kubectl apply -f -
done
kubectl apply --server-side --force-conflicts -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml
kubectl apply -f "$IOT_ROOT/p3/confs/argocd-service.yaml"
for deployment in argocd-server argocd-repo-server argocd-redis; do
  kubectl rollout status -n argocd deployment/$deployment --timeout=300s
done
kubectl rollout status -n argocd statefulset/argocd-application-controller --timeout=300s
if [ -n "${GITHUB_REPO_URL:-}" ]; then
  bash "$IOT_ROOT/p3/scripts/configure.sh" "$GITHUB_REPO_URL" "$GIT_REVISION"
else
  echo 'Cluster and Argo CD ready. Configure GitHub with: bash p3/scripts/configure.sh https://github.com/ACCOUNT/aarchtou-iot.git main'
fi
echo 'Argo CD: https://localhost:8080 (admin); application: http://localhost:8888'
echo 'Get the initial admin password with: bash p3/scripts/password.sh'
