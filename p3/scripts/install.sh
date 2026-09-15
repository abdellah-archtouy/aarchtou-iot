#!/bin/bash
set -euo pipefail
source "$(dirname "$0")/common.sh"
if [ "$(uname -s)" = Linux ]; then
  sudo apt-get update
  sudo apt-get install -y ca-certificates curl git python3 docker.io
  sudo systemctl enable --now docker
  if ! docker info >/dev/null 2>&1; then
    sudo usermod -aG docker "$USER"
    echo 'Docker installed. Log out and back in, then rerun this script.'
    exit 1
  fi
  if [ "$(uname -m)" = aarch64 ]; then
    sudo apt-get install -y qemu-user-static binfmt-support
  fi
elif ! command -v docker >/dev/null; then
  echo 'Install and start Docker Desktop on macOS, then rerun.' >&2
  exit 1
fi
docker info >/dev/null
case "$(uname -m)" in arm64|aarch64) arch=arm64;; x86_64) arch=amd64;; *) echo 'Unsupported architecture' >&2; exit 1;; esac
case "$(uname -s)" in Darwin) os=darwin;; Linux) os=linux;; *) exit 1;; esac
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
# Resolve the current stable k3d release from the official project.
release=$(curl -fsSL https://api.github.com/repos/k3d-io/k3d/releases/latest | python3 -c 'import json,sys; print(json.load(sys.stdin)["tag_name"])')
curl -fsSL "https://github.com/k3d-io/k3d/releases/download/$release/k3d-$os-$arch" -o "$work/k3d"
curl -fsSL "https://github.com/k3d-io/k3d/releases/download/$release/checksums.txt" -o "$work/checksums.txt"
python3 - "$work" "$os" "$arch" <<'PY'
import hashlib,pathlib,sys
root=pathlib.Path(sys.argv[1]); name='k3d-'+sys.argv[2]+'-'+sys.argv[3]
expected=next(line.split()[0] for line in (root/'checksums.txt').read_text().splitlines() if pathlib.Path(line.split()[-1].lstrip('*')).name==name)
assert hashlib.sha256((root/'k3d').read_bytes()).hexdigest()==expected,'k3d checksum mismatch'
PY
install -m 755 "$work/k3d" "$IOT_ROOT/.local/bin/k3d"
if ! command -v kubectl >/dev/null; then
  version=$(curl -fsSL https://dl.k8s.io/release/stable.txt)
  curl -fsSL "https://dl.k8s.io/release/$version/bin/$os/$arch/kubectl" -o "$work/kubectl"
  curl -fsSL "https://dl.k8s.io/release/$version/bin/$os/$arch/kubectl.sha256" -o "$work/kubectl.sha256"
  python3 - "$work" <<'PY'
import pathlib,hashlib,sys
p=pathlib.Path(sys.argv[1]); assert hashlib.sha256((p/'kubectl').read_bytes()).hexdigest()==(p/'kubectl.sha256').read_text().strip()
PY
  install -m 755 "$work/kubectl" "$IOT_ROOT/.local/bin/kubectl"
fi
k3d version
kubectl version --client
