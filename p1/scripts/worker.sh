#!/bin/bash
set -euo pipefail

SERVER_IP="192.168.56.110"
WORKER_IP="192.168.56.111"
TOKEN_FILE="/tmp/iot-k3s-token"
test -s "$TOKEN_FILE"
trap 'rm -f "$TOKEN_FILE"' EXIT

echo "[INFO] Updating package repository and installing dependencies..."
export DEBIAN_FRONTEND=noninteractive
apt-get update -y
apt-get install -y curl net-tools

CLUSTER_IFACE=$(ip -o -4 addr show | awk -v target="$WORKER_IP" 'split($4, address, "/") && address[1] == target {print $2; exit}')
test -n "$CLUSTER_IFACE"

echo "[INFO] Waiting for server API..."
timeout 180 bash -c 'until curl -sk --connect-timeout 3 --max-time 5 https://192.168.56.110:6443/ping >/dev/null; do sleep 2; done'

TOKEN=$(cat "$TOKEN_FILE")

echo "[INFO] Installing K3s in agent/worker mode..."
curl -sfL https://get.k3s.io | K3S_URL="https://${SERVER_IP}:6443" \
  K3S_TOKEN="${TOKEN}" \
  INSTALL_K3S_EXEC="agent --node-name=aarchtousw --node-ip=${WORKER_IP} --flannel-iface=${CLUSTER_IFACE}" sh -

echo "[INFO] Worker node initialization complete."
