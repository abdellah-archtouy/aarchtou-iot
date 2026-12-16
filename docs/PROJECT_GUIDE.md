# Understanding Inception-of-Things

The project teaches three skills in order: automate machines, run applications with Kubernetes, then deploy changes automatically from Git. The bonus replaces the external Git hosting service with your own local GitLab.

## The terms you need

- **Virtual machine (VM):** a complete guest operating system running on a host.
- **Vagrant:** reads a Vagrantfile to create VMs, configure networking and run installation scripts.
- **Container:** an isolated application process packaged with its dependencies. Containers share the kernel of the machine running them.
- **Kubernetes cluster:** one or more nodes that run and manage container workloads. K3s is a lightweight Kubernetes distribution.
- **Controller/control plane:** manages cluster state and decides where workloads run. K3s server nodes can also run workloads.
- **Agent/worker:** joins the control plane and runs workloads assigned to it.
- **Pod:** Kubernetes's smallest deployable workload, containing one or more containers.
- **Deployment:** declares the container image and replica count. Kubernetes maintains those replicas and replaces failed pods.
- **Service:** provides a stable network endpoint for pods, whose individual addresses can change.
- **Ingress:** routes incoming HTTP requests by host name or path to Services. A controller such as Traefik implements those rules.
- **Namespace:** groups Kubernetes resources within a cluster. It is not a separate VM or cluster.
- **kubectl:** the command used to inspect and manage Kubernetes resources.

## Part 1: automate two machines and create a cluster

Create two Debian VMs with Vagrant. Their hostnames are `aarchtouS` and `aarchtouSW`, and their dedicated private IPs are `192.168.56.110` and `192.168.56.111`. Each has one CPU and 1024 MB RAM. SSH access uses keys rather than password prompts.

The first VM runs K3s in server/controller mode. The second runs K3s in agent mode and joins the server using its URL and a shared token. The token is generated on the host and uploaded to both VMs. It must not be committed to Git.

The two VMs form **one cluster**, not two separate clusters. Kubernetes node names are lowercase (`aarchtous`, `aarchtousw`); Linux hostnames keep the required suffixes.

Files: `p1/Vagrantfile`, `p1/scripts/server.sh`, `p1/scripts/worker.sh`.

Demonstrate passwordless SSH, the IPs, and `kubectl get nodes -o wide` showing both nodes Ready. `p1/scripts/check.sh` also tests networking between pods on different nodes.

## Part 2: deploy three applications and route HTTP requests

Create a separate single VM at `192.168.56.110`, with K3s server mode. Halt Part 1 before running Part 2 because their required IPs overlap.

Run three different web applications. This repository uses BusyBox HTTPD serving different HTML pages. app1 and app3 have one replica each; app2 has three replicas.

The request path is: client → Traefik Ingress controller → Ingress rule → Service → application pod.

The HTTP Host header selects the application:

| Host header | Result |
| --- | --- |
| app1.com | app1 |
| app2.com | app2, backed by three replicas |
| Any other host, or a request directly to the IP | app3 |

The Host header is part of the HTTP request; it is not the Linux hostname. Curl can set it without changing DNS. A browser needs a hosts-file or DNS mapping for named applications.

Files: `p2/Vagrantfile`, `p2/scripts/server.sh`, `p2/confs/applications.yaml`. The configuration contains Deployments, Services, ConfigMaps holding page content and the Ingress rules.

Demonstrate curl responses for all routes, three Ready app2 pods and the Ingress configuration. You do not need to write a complex web application for this part.

## Part 3: deploy automatically when Git changes

Use K3d instead of Vagrant for this part. K3d runs K3s nodes inside Docker containers. The subject still requires working inside a host VM; Part 3 does not use Vagrant to create its cluster nodes.

Install Docker, k3d and kubectl using the dependency script. Create two important namespaces: `argocd` for Argo CD and `dev` for the application.

Argo CD watches Kubernetes configuration files in a **public GitHub repository**. The name must include a team member's login. Our Application watches `p3/confs/app` on the selected branch.

There are two distinct repositories/services involved:

- **GitHub** stores Kubernetes configuration, such as the Deployment specifying an image tag.
- **Docker Hub** stores the actual application image, `wil42/playground:v1` or `wil42/playground:v2`.

The change path is: edit the image tag in the Deployment → commit and push to GitHub → Argo CD detects the difference → Argo CD updates Kubernetes → Kubernetes rolls out a new pod → the HTTP response changes from v1 to v2.

This is GitOps/continuous deployment. Argo CD does not build the Docker image. Wil's images are already built and published, so you do not need to create a Docker Hub account unless you choose to replace them with your own application.

Automatic synchronization applies Git changes. Self-healing restores Git's declared configuration after manual drift. Pruning removes resources that are deleted from Git. These are enabled in our Argo CD Application.

Files: `p3/scripts/install.sh`, `p3/scripts/setup.sh`, `p3/confs/cluster.yaml`, `p3/confs/application.yaml`, and `p3/confs/app/`.

Demonstrate the namespaces, an application pod in dev, Argo CD Synced/Healthy, and a Git-driven v1 → v2 update verified by `curl http://localhost:8888/`. A direct kubectl image change alone does not satisfy the Git-driven update requirement.

## Bonus: host Git locally with GitLab

Keep the Part 3 cluster and add GitLab in a dedicated `gitlab` namespace. GitLab runs locally, stores its data in persistent volumes and hosts a public local repository containing the application's Kubernetes manifests.

The deployment path becomes: commit in local GitLab → Argo CD detects the change → Kubernetes rolls out the application. Docker Hub still supplies the same application images.

Argo CD uses GitLab's internal Kubernetes service URL. Your browser uses http://localhost:8081. The internal URL is necessary because localhost inside Argo CD's pod would refer to that pod rather than the GitLab server.

Files: `bonus/confs/gitlab.yaml`, `bonus/confs/application.yaml` and `bonus/scripts/`. The version script creates a commit in GitLab and checks Argo CD's automatic rollout.

Demonstrate local GitLab, the gitlab namespace, a repository containing the manifests, and v1 → v2 deployment changes coming from that repository. The bonus is evaluated only when all mandatory parts work.

## Why I asked for a GitHub URL

It is the address of the public repository Argo CD must watch for Part 3, for example `https://github.com/YOUR_USERNAME/aarchtou-iot.git`. It is not a password or token. You can create this repository after you understand the project. GitHub authentication is needed to push from your machine; Argo CD needs no GitHub credentials to read a public repository.

## Cleanup

Run `bash scripts/cleanup.sh` to stop this project's Vagrant VMs and K3d cluster, remove temporary test namespaces and delete temporary API-token files. Source files, Git commits, credentials and GitLab volumes are preserved. Unrelated Docker containers are not changed.
