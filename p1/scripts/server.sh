#!/bin/bash
set -euo pipefail

SERVER_IP="192.168.56.110"
TOKEN_FILE="/tmp/iot-k3s-token"
test -s "$TOKEN_FILE"
TOKEN=$(cat "$TOKEN_FILE")
trap 'rm -f "$TOKEN_FILE"' EXIT

echo "[INFO] Updating package repository and installing dependencies..."
export DEBIAN_FRONTEND=noninteractive
apt-get update -y
apt-get install -y curl net-tools

CLUSTER_IFACE=$(ip -o -4 addr show | awk -v target="$SERVER_IP" 'split($4, address, "/") && address[1] == target {print $2; exit}')
test -n "$CLUSTER_IFACE"

echo "[INFO] Installing K3s in server mode..."
curl -sfL https://get.k3s.io | K3S_TOKEN="$TOKEN" INSTALL_K3S_EXEC="server \
  --node-ip=${SERVER_IP} \
  --node-name=aarchtous \
  --flannel-iface=${CLUSTER_IFACE} \
  --advertise-address=${SERVER_IP} \
  --write-kubeconfig-mode 600" sh -

echo "[INFO] Waiting for server node readiness..."
timeout 180 bash -c 'until kubectl get node aarchtous >/dev/null 2>&1; do sleep 2; done'
kubectl wait --for=condition=Ready node/aarchtous --timeout=180s

echo "[INFO] Setting up kubectl alias and environment for vagrant user..."
mkdir -p /home/vagrant/.kube
cp /etc/rancher/k3s/k3s.yaml /home/vagrant/.kube/config
chown -R vagrant:vagrant /home/vagrant/.kube
chmod 600 /home/vagrant/.kube/config

# Bash reads .bashrc for SSH commands, but Debian returns early for
# noninteractive shells. Put required environment settings before that return.
if ! grep -q '^# IoT SSH environment$' /home/vagrant/.bashrc; then
  sed -i '1i # IoT SSH environment\nexport PATH="/usr/local/bin:$PATH"\nexport KUBECONFIG=/home/vagrant/.kube/config' /home/vagrant/.bashrc
fi

if ! grep -q '^export KUBECONFIG=/home/vagrant/.kube/config$' /home/vagrant/.bashrc; then
cat << 'EOF' >> /home/vagrant/.bashrc
export KUBECONFIG=/home/vagrant/.kube/config
alias k='kubectl'
EOF
fi

echo "[INFO] Server node initialization complete."
