#!/bin/bash
set -euo pipefail
source "$(dirname "$0")/common.sh"
case "${1:-}" in v1|v2) ;; *) echo 'Usage: version.sh v1|v2 [--push]' >&2; exit 1;; esac
python3 - "$IOT_ROOT/p3/confs/app/deployment.yaml" "$1" <<'PY'
import pathlib,re,sys
p=pathlib.Path(sys.argv[1]); p.write_text(re.sub(r'wil42/playground:v[12]', 'wil42/playground:'+sys.argv[2], p.read_text()))
PY
if [ "${2:-}" = --push ]; then
  git -C "$IOT_ROOT" add p3/confs/app/deployment.yaml
  git -C "$IOT_ROOT" commit -m "Deploy playground $1"
  git -C "$IOT_ROOT" push
else
  echo "Updated deployment to $1. Commit and push it to GitHub to trigger Argo CD."
fi
