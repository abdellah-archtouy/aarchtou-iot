#!/bin/bash
IOT_ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
export PATH="$IOT_ROOT/.local/bin:$PATH"
export KUBECONFIG="${IOT_KUBECONFIG:-$IOT_ROOT/.local/kubeconfig}"
mkdir -p "$IOT_ROOT/.local"
if [ -f "$IOT_ROOT/p3/confs/env" ]; then
  # This is a local configuration file under the user's control.
  source "$IOT_ROOT/p3/confs/env"
fi
GIT_REVISION=${GIT_REVISION:-main}
