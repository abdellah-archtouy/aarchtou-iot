# Bonus: local GitLab

Complete and demonstrate all mandatory parts before evaluating the bonus.

```sh
bash p3/scripts/setup.sh
bash bonus/scripts/setup.sh
bash bonus/scripts/check.sh v1
```

The bonus runs the official GitLab Community Edition container in a StatefulSet in the dedicated `gitlab` namespace of the Part 3 K3d cluster. The official `latest` tag tracks the latest stable release. Persistent claims retain configuration, logs and repository data across pod restarts. GitLab is tuned for this small lab by using a single Puma process, limiting Sidekiq concurrency and disabling bundled monitoring, KAS and the container registry. No Helm installation is needed.

Allow at least 8 GB of Docker memory for this cluster; initial image download and initialization can take 10–30 minutes. The setup waits for readiness and fails if GitLab does not become ready in its bounded startup window.

- GitLab UI: http://localhost:8081 (username `root`)
- Root password: `bash bonus/scripts/password.sh`
- Public local repository: http://localhost:8081/root/aarchtou-iot
- Argo CD UI: https://localhost:8080
- Playground: http://localhost:8888

Setup creates the public `root/aarchtou-iot` GitLab repository and commits the playground manifests to `main`. A temporary API token is generated inside GitLab, used without logging its value and revoked after use. Its local file is deleted on exit. An existing repository is preserved when rerunning setup.

Argo CD uses the internal Kubernetes service URL `http://gitlab.gitlab.svc.cluster.local:8080/root/aarchtou-iot.git`, which is reachable from its repo-server. It watches the `manifests` directory with automatic synchronization. Browser and host Git clients use localhost:8081.

Demonstrate both versions through GitLab commits:

```sh
bash bonus/scripts/version.sh v2
bash bonus/scripts/version.sh v1
```

Each command commits the image version in GitLab, asks Argo CD to refresh repository state, then verifies automatic synchronization and the HTTP response. You can also clone the local repository and edit/commit/push normally with your GitLab credentials. These changes go through GitLab; they do not directly mutate the deployed image.

Return to the mandatory GitHub source:

```sh
bash p3/scripts/configure.sh https://github.com/YOUR_ACCOUNT/aarchtou-iot.git main
bash p3/scripts/check.sh v1
```

To inspect startup, use the workspace kubeconfig:

```sh
export KUBECONFIG="$PWD/.local/kubeconfig"
kubectl get pods,pvc -n gitlab
kubectl logs gitlab-0 -n gitlab --tail=50
kubectl get application playground -n argocd -o yaml
```

Deleting the K3d cluster removes GitLab's local storage. Export your Git repositories before deleting it.
