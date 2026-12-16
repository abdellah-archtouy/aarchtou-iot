#!/bin/bash
# Stop this project's lab while preserving repository data and credentials.
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
export PATH="$root/.local/bin:$PATH"
export KUBECONFIG="$root/.local/kubeconfig"
if command -v kubectl >/dev/null && [ -f "$KUBECONFIG" ] && kubectl cluster-info >/dev/null 2>&1; then
  namespaces=$(kubectl get namespaces -o name | sed -n '/^namespace\/iot-check-/p')
  if [ -n "$namespaces" ]; then
    while IFS= read -r namespace; do
      kubectl delete "$namespace" --wait=false
    done <<< "$namespaces"
  fi
fi
for part in p1 p2; do
  if [ -d "$root/$part/.vagrant/machines" ]; then
    (cd "$root/$part" && vagrant halt)
  fi
done
if command -v k3d >/dev/null && docker info >/dev/null 2>&1; then
  if k3d cluster list -o json | python3 -c 'import json,sys; sys.exit(0 if any(c["name"]=="iot" for c in json.load(sys.stdin)) else 1)'; then
    k3d cluster stop iot
  fi
fi
# These paths hold only our temporary files, not persistent lab data.
find "$root/p1" "$root/p2" "$root/p3" "$root/bonus" -type d -name __pycache__ -prune -exec rm -rf {} +
find "$root/.local" -maxdepth 1 -type f -name 'gitlab-api.*' -delete
printf '%s\n' 'Lab stopped. Source, Git commits, credentials and GitLab volumes are preserved.'
