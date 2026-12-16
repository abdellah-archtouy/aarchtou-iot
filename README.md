# Inception-of-Things

Implementation of subject version 4.0 for team login `aarchtou`.

| Part | Environment | Behavior |
| --- | --- | --- |
| p1 | Two Debian 13 Vagrant VMs | K3s controller and agent, passwordless SSH |
| p2 | One Debian 13 Vagrant VM | app1.com → app1, app2.com → app2 (3 replicas), all other hosts → app3 |
| p3 | K3d on a host VM, no Vagrant | Argo CD automatically deploys a public GitHub repository to `dev` |
| bonus | Same K3d cluster | Latest stable official GitLab CE in `gitlab`, local Git repository driving Argo CD |

The subject requires the entire project to run in a virtual machine. For evaluation, use a Linux host VM with sufficient resources and virtualization support for Vagrant/VirtualBox. Docker Desktop on this Mac is used for local development checks; it does not replace that evaluation requirement. The bonus is resource intensive: allow at least 8 GB for Docker and enough disk for GitLab's image and persistent storage. Increase memory if GitLab is OOM-killed.

Part 1 and Part 2 use the same mandated IP. Halt one before starting the other:

```sh
(cd p1 && vagrant halt)
(cd p2 && vagrant up --provider=virtualbox && bash scripts/check.sh)
```

For Part 3, create a **public** GitHub repository with `aarchtou` in its name and push this project, including `p3/confs/app`. Do not commit generated credentials, `.local`, or Vagrant state. See [p3/README.md](p3/README.md) for the version-change demonstration.

```sh
bash p3/scripts/install.sh
cp p3/confs/env.example p3/confs/env
# Edit p3/confs/env with your real public GitHub URL and branch.
bash p3/scripts/setup.sh
bash p3/scripts/check.sh v1
```

Only after all mandatory checks pass, run the bonus:

```sh
bash bonus/scripts/setup.sh
bash bonus/scripts/check.sh v1
bash bonus/scripts/version.sh v2
bash bonus/scripts/version.sh v1
```

GitLab setup changes the `playground` Argo CD Application to watch the local GitLab repository. Restore GitHub with `bash p3/scripts/configure.sh <public-github-url> main`.

Scripts belong in each part's `scripts` directory and configuration belongs in `confs`. The scripts store tools, kubeconfig and generated credentials in the ignored `.local` directory at the project root. They select the `iot` cluster's kubeconfig without changing your default Kubernetes context.

The check scripts create temporary workloads only where stated. Removing a K3d cluster deletes its local GitLab storage; export any repositories you want to keep before doing so.

For a part-by-part explanation, read [docs/PROJECT_GUIDE.md](docs/PROJECT_GUIDE.md). To stop the lab after testing while preserving its data, run `bash scripts/cleanup.sh`.
