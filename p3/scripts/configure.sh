#!/bin/bash
set -euo pipefail
source "$(dirname "$0")/common.sh"
repo=${1:-${GITHUB_REPO_URL:-}}
revision=${2:-$GIT_REVISION}
case "$repo" in *YOUR_ACCOUNT*|*'${'*) echo 'Replace the example URL with your real public GitHub repository.' >&2; exit 1;; esac
case "$repo" in https://github.com/*aarchtou*.git|https://github.com/*aarchtou*) ;; *) echo 'Provide a public GitHub HTTPS repository URL containing the team login aarchtou.' >&2; exit 1;; esac
# Verify public read access without prompting for GitHub credentials.
GIT_TERMINAL_PROMPT=0 git ls-remote --exit-code "$repo" "$revision" >/dev/null
python3 - "$IOT_ROOT/p3/confs/application.yaml" "$repo" "$revision" <<'PY' | kubectl apply -f -
import pathlib,sys,json
s=pathlib.Path(sys.argv[1]).read_text()
print(s.replace('${GITHUB_REPO_URL}',json.dumps(sys.argv[2])).replace('${GIT_REVISION}',json.dumps(sys.argv[3])))
PY
kubectl annotate application playground -n argocd argocd.argoproj.io/refresh=hard --overwrite
echo 'Argo CD now watches the repository. Run p3/scripts/check.sh after pushing the manifests.'
