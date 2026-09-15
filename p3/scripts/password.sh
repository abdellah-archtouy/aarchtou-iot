#!/bin/bash
set -euo pipefail
source "$(dirname "$0")/common.sh"
kubectl get secret argocd-initial-admin-secret -n argocd -o jsonpath='{.data.password}' | python3 -c 'import base64,sys; print(base64.b64decode(sys.stdin.read()).decode())'
