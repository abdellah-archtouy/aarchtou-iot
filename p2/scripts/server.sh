#!/bin/bash
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive
apt-get update -y
apt-get install -y curl
interface=$(ip -o -4 addr show | awk 'split($4,a,"/") && a[1]=="192.168.56.110" {print $2; exit}')
test -n "$interface"
curl -fsSL https://get.k3s.io | INSTALL_K3S_EXEC="server --node-name=aarchtous --node-ip=192.168.56.110 --advertise-address=192.168.56.110 --flannel-iface=$interface --write-kubeconfig-mode=600" sh -
timeout 180 bash -c 'until kubectl get node aarchtous >/dev/null 2>&1; do sleep 2; done'
kubectl wait --for=condition=Ready node/aarchtous --timeout=180s
install -d -m 700 -o vagrant -g vagrant /home/vagrant/.kube
install -m 600 -o vagrant -g vagrant /etc/rancher/k3s/k3s.yaml /home/vagrant/.kube/config
if ! grep -q '^# IoT SSH environment$' /home/vagrant/.bashrc; then
  sed -i '1i # IoT SSH environment\nexport PATH="/usr/local/bin:$PATH"\nexport KUBECONFIG=/home/vagrant/.kube/config' /home/vagrant/.bashrc
fi
kubectl apply -f /tmp/iot-p2-applications.yaml
timeout 240 bash -c 'until kubectl get deployment traefik -n kube-system >/dev/null 2>&1; do sleep 2; done'
kubectl rollout status -n kube-system deployment/traefik --timeout=240s
for app in app1 app2 app3; do
  kubectl rollout status -n apps deployment/$app --timeout=180s
done
rm -f /tmp/iot-p2-applications.yaml
