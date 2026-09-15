#!/bin/bash
set -euo pipefail
source "$(dirname "$0")/../../p3/scripts/common.sh"
kubectl get secret gitlab-root -n gitlab -o jsonpath='{.data.password}' | python3 -c 'import base64,sys; print(base64.b64decode(sys.stdin.read()).decode())'
