# Part 2: K3s and three applications

Halt Part 1 before starting this VM; both parts require `192.168.56.110`.

```sh
(cd ../p1 && vagrant halt)
vagrant up --provider=virtualbox
bash scripts/check.sh
```

The single Debian 13 VM has hostname `aarchtouS`, one CPU and 1024 MB RAM. K3s runs in server mode. Traefik is the Ingress controller. Each application serves its own HTML page from a ConfigMap using BusyBox HTTPD.

```sh
curl -H 'Host: app1.com' http://192.168.56.110/
curl -H 'Host: app2.com' http://192.168.56.110/
curl -H 'Host: anything.example' http://192.168.56.110/
curl http://192.168.56.110/
vagrant ssh aarchtouS -c 'kubectl get deployment,service,ingress -n apps'
```

The first two requests return app1 and app2. Both remaining requests return app3. app2 has three replicas; app1 and app3 have one each. The Ingress includes explicit host rules and a hostless fallback; show it during evaluation with `kubectl describe ingress applications -n apps`.

For browser access to named applications, map `app1.com` and `app2.com` to `192.168.56.110` in your host's hosts file. Curl's Host header works without any hosts-file changes.

After changing the manifests, run `vagrant provision` followed by `bash scripts/check.sh`.
