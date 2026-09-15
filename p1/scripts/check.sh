#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

# Fail clearly if VM creation or startup has not completed.
states=$(vagrant status --machine-readable)
for node in aarchtouS aarchtouSW; do
  state=$(printf '%s\n' "$states" | awk -F, -v node="$node" '$2 == node && $3 == "state" {print $4}')
  if [ "$state" != running ]; then
    echo "[FAIL] $node is ${state:-unavailable}. From p1, run: vagrant up --provider=virtualbox --provision" >&2
    exit 1
  fi
done

# SSH must work without passwords. Wait for services to complete startup.
check_machine() {
  vagrant ssh "$1" -c "bash -s -- $1 $2 $3" <<'CHECK'
set -euo pipefail
node=$1
ip=$2
service=$3
test "$(hostname)" = "$node"
ip -4 addr show | grep -q "$ip/"
if ! systemctl cat "$service" >/dev/null 2>&1; then
  echo "[FAIL] $service is not installed on $node. Run vagrant provision $node from p1." >&2
  exit 1
fi
echo "[INFO] Waiting for $service on $node..."
if ! timeout 180 bash -c 'until systemctl is-active --quiet "$1"; do sleep 2; done' _ "$service"; then
  echo "[FAIL] $service did not become active on $node within 180 seconds." >&2
  systemctl status "$service" --no-pager || true
  exit 1
fi
echo "[PASS] SSH, hostname, private IP and $service on $node."
CHECK
}
check_machine aarchtouS 192.168.56.110 k3s
check_machine aarchtouSW 192.168.56.111 k3s-agent
vagrant ssh aarchtouS -c 'kubectl get nodes -o wide'

# Exercise kubectl as the unprivileged Vagrant user and test traffic from
# a pod on the controller to a service backed by a pod on the worker.
vagrant ssh aarchtouS -c 'bash -s' <<'REMOTE'
set -euo pipefail
export KUBECONFIG=/home/vagrant/.kube/config
timeout 180 bash -c 'until kubectl get node aarchtous aarchtousw >/dev/null 2>&1; do sleep 2; done'
kubectl wait --for=condition=Ready node/aarchtous node/aarchtousw --timeout=180s
kubectl get nodes -o wide
test "$(kubectl get nodes --no-headers | wc -l)" -eq 2
namespace="iot-check-$(date +%s)"
kubectl create namespace "$namespace"
trap 'kubectl delete namespace "$namespace" --wait=false' EXIT
kubectl apply -n "$namespace" -f - <<'YAML'
apiVersion: v1
kind: Pod
metadata:
  name: web
  labels:
    app: web
spec:
  nodeName: aarchtousw
  containers:
    - name: web
      image: busybox:1.37
      command: [sh, -c, 'mkdir -p /www; echo cluster-ok > /www/index.html; exec httpd -f -p 8080 -h /www']
---
apiVersion: v1
kind: Service
metadata:
  name: web
spec:
  selector:
    app: web
  ports:
    - port: 80
      targetPort: 8080
---
apiVersion: v1
kind: Pod
metadata:
  name: client
spec:
  nodeName: aarchtous
  containers:
    - name: client
      image: busybox:1.37
      command: [sleep, '600']
YAML
kubectl wait -n "$namespace" --for=condition=Ready pod/web pod/client --timeout=180s
kubectl exec -n "$namespace" client -- sh -c 'for attempt in 1 2 3 4 5; do wget -T 5 -qO- http://web/ | grep -qx cluster-ok && exit 0; sleep 2; done; exit 1'
echo '[PASS] SSH, node readiness, kubectl, DNS, service routing and cross-node pod traffic.'
REMOTE
