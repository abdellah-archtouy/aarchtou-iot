# Part 1

Requires Vagrant and VirtualBox 7.1 or newer with support for the host CPU architecture. The Vagrantfile selects the ARM64 or AMD64 Debian 13 box automatically.

From this directory:

```sh
vagrant up --provider=virtualbox
bash scripts/check.sh
```

The check verifies passwordless SSH, hostnames, private IPs, K3s services, both nodes becoming Ready, kubectl access as the Vagrant user, and DNS/service traffic between pods on different nodes. Its temporary namespace is deleted after the check.

```sh
vagrant ssh aarchtouS
kubectl get nodes -o wide
```

The Linux hostnames are `aarchtouS` and `aarchtouSW`; Kubernetes node names are lowercase. Each machine has one CPU and 1024 MB RAM. Cluster traffic uses the interface carrying `192.168.56.110` or `192.168.56.111`.

`confs/token` is generated locally and uploaded to both guests. Keep it private and preserve it when reprovisioning an existing cluster. It is excluded from Git. Use `vagrant provision` to rerun both provisioning scripts.

The old incompatible x86 VM state on this Mac is preserved in `.vagrant-x86-backup`; the old VM has not been deleted.

For subject compliance, run the project inside a host virtual machine with the required virtualization support.
