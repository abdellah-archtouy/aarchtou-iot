#!/bin/bash
set -euo pipefail
source "$(dirname "$0")/../../p3/scripts/common.sh"
# Generate a short-lived API token inside GitLab. Never print it or commit it.
token_file=$(mktemp "$IOT_ROOT/.local/gitlab-api.XXXXXX")
chmod 600 "$token_file"
trap 'rm -f "$token_file"' EXIT
kubectl exec -n gitlab gitlab-0 -- gitlab-rails runner "user = User.find_by_username('root'); token = user.personal_access_tokens.create!(name: 'iot-bootstrap', scopes: ['api'], expires_at: 1.day.from_now); puts token.token" > "$token_file"
python3 "$IOT_ROOT/bonus/scripts/repository.py" seed "$token_file"
kubectl apply -f "$IOT_ROOT/bonus/confs/application.yaml"
kubectl annotate application playground -n argocd argocd.argoproj.io/refresh=hard --overwrite
echo 'Argo CD now watches the public repository hosted in the local GitLab namespace.'
