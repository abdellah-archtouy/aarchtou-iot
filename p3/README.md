# Part 3: K3d and Argo CD

K3s is the lightweight Kubernetes distribution. K3d runs K3s nodes as Docker containers, making a local Kubernetes cluster without the Vagrant guest VMs used in the earlier parts. Run these scripts inside the Linux host VM for evaluation. No Vagrantfile is used in Part 3.

The installer sets up Docker and dependencies on Debian/Ubuntu, then installs checksum-verified k3d and, if absent, kubectl into the project's `.local/bin`. On macOS, start Docker Desktop first. If the Linux installer adds your user to the Docker group, log out and back in before rerunning.

Create a public GitHub repository whose name contains `aarchtou`. Push this project on the `main` branch, including `p3/confs/app`. If the local directory is not yet a Git repository:

```sh
 git init -b main
 git add .
 git commit -m 'Implement Inception-of-Things'
 git remote add origin https://github.com/YOUR_ACCOUNT/aarchtou-iot.git
 git push -u origin main
```

Replace the URL with your real repository. GitHub authentication must be configured on your machine.

From the project root:

```sh
bash p3/scripts/install.sh
cp p3/confs/env.example p3/confs/env
# Set GITHUB_REPO_URL and GIT_REVISION in p3/confs/env.
bash p3/scripts/setup.sh
bash p3/scripts/check.sh v1
```

Without a repository URL, setup installs the cluster and Argo CD but deliberately does not create an Application pointing at an invented repository. Configure it after pushing your files:

```sh
bash p3/scripts/configure.sh https://github.com/YOUR_ACCOUNT/aarchtou-iot.git main
bash p3/scripts/check.sh v1
```

The `argocd` namespace contains Argo CD; `dev` contains the playground application. The Application watches `p3/confs/app`, automatically synchronizes changes, prunes removed resources and repairs drift. The official stable Argo CD installation manifests are applied using server-side apply.

- Argo CD UI: https://localhost:8080 (username `admin`; local self-signed certificate)
- Initial Argo CD password: `bash p3/scripts/password.sh`
- Application: http://localhost:8888

Passwords are displayed only by the password scripts; do not commit them. Tools use the ignored `.local/kubeconfig`. For manual inspection:

```sh
export KUBECONFIG="$PWD/.local/kubeconfig"
kubectl get ns
kubectl get pods -n dev
kubectl get applications -n argocd
```

Demonstrate the required Git-driven update:

```sh
bash p3/scripts/version.sh v2 --push
bash p3/scripts/check.sh v2
bash p3/scripts/version.sh v1 --push
bash p3/scripts/check.sh v1
```

`--push` commits and pushes only the deployment manifest. Omit it to edit the file and commit manually. A manual `kubectl set image` is not the evaluation demonstration: the deployed version must come from Git and Argo CD must synchronize it.

Wil's subject image is AMD64-only. On Apple Silicon, setup imports both versions into K3d; Docker Desktop must have AMD64 emulation enabled. On Linux ARM, the installer adds QEMU/binfmt packages; check that AMD64 emulation works before evaluation. A native AMD64 Linux host VM avoids emulation.

The K3d cluster reserves localhost ports 8080, 8081 and 8888, including the bonus's GitLab port. Reuse the same cluster for the bonus. A preexisting cluster named `iot` must have these mappings; the scripts do not delete or recreate existing clusters.
