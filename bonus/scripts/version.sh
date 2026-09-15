#!/bin/bash
set -euo pipefail
source "$(dirname "$0")/../../p3/scripts/common.sh"
case "${1:-}" in v1|v2) ;; *) echo 'Usage: version.sh v1|v2' >&2; exit 1;; esac
token_file=$(mktemp "$IOT_ROOT/.local/gitlab-api.XXXXXX")
chmod 600 "$token_file"
trap 'rm -f "$token_file"' EXIT
kubectl exec -n gitlab gitlab-0 -- gitlab-rails runner "user = User.find_by_username('root'); token = user.personal_access_tokens.create!(name: 'iot-version', scopes: ['api'], expires_at: 1.day.from_now); puts token.token" > "$token_file"
python3 "$IOT_ROOT/bonus/scripts/repository.py" "$1" "$token_file"
# Refresh repository discovery; Argo CD performs the deployment automatically.
kubectl annotate application playground -n argocd argocd.argoproj.io/refresh=hard --overwrite
bash "$IOT_ROOT/bonus/scripts/check.sh" "$1"
