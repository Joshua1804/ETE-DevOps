# ETE – DevOps (MCA523-5), December 2026

All work was executed on a local Docker Desktop Kubernetes cluster (context `docker-desktop`).
Evidence (real command output) is in [`evidence/`](evidence/).

| Question | Folder | Evidence |
|---|---|---|
| 1a Kubernetes Deployment, Service, scaling, rolling update | [`q1a-kubernetes/`](q1a-kubernetes) | `evidence/q1a-*.txt` |
| 1b Job, CronJob, ConfigMap, Secret, Helm | [`q1b-jobs-config-helm/`](q1b-jobs-config-helm) | `evidence/q1b-*.txt` |
| 2a CI/CD (Jenkinsfile + GitHub Actions) | [`q2a-cicd/`](q2a-cicd) | `evidence/q2a-pipeline-local-run.txt` |
| 2b Prometheus / Alertmanager / Grafana | [`q2b-monitoring/`](q2b-monitoring) | `evidence/q2b-failure-simulation.txt` |
| 3 Node.js + Git + GitHub Actions + Docker Compose | [`q3-nodejs-compose/`](q3-nodejs-compose) | `evidence/q3-*.txt` |

Shared application: [`app/`](app) – Node/Express "Cats vs Dogs" voting app with `/healthz`, `/api/vote/:choice`,
`/api/votes`, `/api/info`, `/api/burn` (CPU load generator for the lab) and `/metrics` (Prometheus).
Unit tests: `cd app && npm test` (4 passing).

## Build the images
```bash
cd app
docker build -t catsdogs:1.0.0 --build-arg APP_VERSION=1.0.0 .
docker build -t catsdogs:2.0.0 --build-arg APP_VERSION=2.0.0 --build-arg APP_BANNER="Cats vs Dogs v2 - Now with metrics!" .
kind load docker-image catsdogs:1.0.0 catsdogs:2.0.0 --name desktop   # Docker Desktop's kind-based cluster
```

## Q1a – Kubernetes
```bash
kubectl apply -f q1a-kubernetes/namespace.yaml -f q1a-kubernetes/deployment.yaml -f q1a-kubernetes/service.yaml
kubectl -n catsdogs get pods,deployments
kubectl -n catsdogs scale deployment catsdogs --replicas=4
kubectl -n catsdogs set image deployment/catsdogs catsdogs=catsdogs:2.0.0     # rolling update (maxUnavailable: 0)
kubectl -n catsdogs rollout status deployment/catsdogs && kubectl -n catsdogs rollout history deployment/catsdogs
kubectl -n catsdogs port-forward svc/catsdogs 8080:80                          # then open http://localhost:8080
```
Design choices: 2 replicas; requests `100m/128Mi`, limits `250m/256Mi`; readiness + liveness probes on `/healthz`;
`RollingUpdate` with `maxSurge: 1, maxUnavailable: 0` so there is zero downtime; NodePort Service on `30080`.

## Q1b – Job, CronJob, ConfigMap, Secret, Helm
```bash
cd q1b-jobs-config-helm
kubectl apply -f configmap.yaml
kubectl -n catsdogs create secret generic catsdogs-db-secret --from-literal=DB_USER=catsdogs_app --from-literal=DB_PASSWORD="$(openssl rand -base64 18)"
kubectl apply -f app-pod-with-config.yaml -f job.yaml -f cronjob.yaml
kubectl -n catsdogs get jobs,cronjobs
helm install catsdogs helm/catsdogs -n catsdogs-helm --create-namespace
helm upgrade catsdogs helm/catsdogs -n catsdogs-helm --set config.banner="Cats vs Dogs - Helm Upgraded!" --set replicaCount=3
helm list -n catsdogs-helm && helm history catsdogs -n catsdogs-helm
```
`secret.yaml` contains placeholders only – the real value is created imperatively and never committed.
The chart adds `checksum/config` annotations so a changed ConfigMap/Secret automatically rolls the Pods on `helm upgrade`.

## Q2a – CI/CD
* [`q2a-cicd/Jenkinsfile`](q2a-cicd/Jenkinsfile) – stages: Checkout → Build → Test → Publish Image → Deploy → Verify, `githubPush()` trigger + SCM polling, auto-rollback on failure. Jenkins lab instance (Docker + kubectl + Configuration-as-Code, job pre-created): `q2a-cicd/jenkins/start.sh` → http://localhost:8081.
  Build #1 failed in *Verify* (picked a terminating pod), fixed in the next commit; build #2 was triggered automatically by the SCM change and passed; build #3 passed. Logs: `evidence/q2a-jenkins-build*-console.txt`.
  `REGISTRY_MODE=local` (lab default) side-loads the image into the cluster node; `REGISTRY_MODE=dockerhub` pushes using Jenkins credential `dockerhub-creds`.
* [`.github/workflows/cicd.yml`](.github/workflows/cicd.yml) – GitHub Actions: build+test → publish (Docker Hub, skipped until secrets `DOCKERHUB_USERNAME`/`DOCKERHUB_TOKEN` exist) → deploy to an ephemeral kind cluster and verify the new version.
* `q2a-cicd/run-pipeline-local.sh <build#>` executes the same stages locally against the cluster (registry push replaced by `kind load`);
  its real output is in `evidence/q2a-pipeline-local-run.txt` – image tag `catsdogs:7-7307` rolled out to 4/4 pods and answered `/api/info`.

## Q2b – Monitoring
```bash
./q2b-monitoring/deploy.sh                                      # Prometheus, Alertmanager, Grafana, node-exporter, webhook receiver
kubectl -n monitoring port-forward svc/prometheus 9090 &         # http://localhost:9090
kubectl -n monitoring port-forward svc/alertmanager 9093 &       # http://localhost:9093
kubectl -n monitoring port-forward svc/grafana 3001:3000 &       # http://localhost:3001  (dashboard: "Cats vs Dogs - Application Health")
./q2b-monitoring/simulate-failure.sh                            # CPU saturation + outage, prints alert states
```
* Config: `config/prometheus.yml`, `config/alert-rules.yml`, `config/alertmanager.yml`, `config/grafana-dashboard.json`.
* Exporters: the app's built-in `prom-client` `/metrics` endpoint (discovered per-Pod via `kubernetes_sd_configs`) and `node-exporter`.
* Alerts: `CatsDogsDown` (no healthy pod), `CatsDogsPodDown`, `CatsDogsHighCPU` (>0.15 core = 60 % of the 0.25 limit), `CatsDogsHighMemory`.
* Dashboard: pods available, request rate, CPU/pod, memory/pod, up/down state, node CPU.
* Notifications go to a `webhook-logger` receiver (stand-in for Slack/e-mail; SMTP block is shown commented in `alertmanager.yml`).

## Q3 – Node.js + Git + GitHub Actions + Docker Compose
```bash
cd q3-nodejs-compose
npm install && npm test
docker compose up -d --build            # app on :3100 + MongoDB (private network `backend`, named volume `mongo-data`)
curl localhost:3100/health; curl localhost:3100/visits
docker tag local/visitor-notes:latest <dockerhub-user>/visitor-notes:1.0.0
docker login && docker push <dockerhub-user>/visitor-notes:1.0.0
```
Git flow already performed locally (`git log --graph`): initial commit → `feature/add-version-endpoint` → merged to `main` with a merge commit.
To connect GitHub: `gh repo create <name> --public --source=. --push`, then open the PR with `gh pr create`.
Workflow: `.github/workflows/ci.yml` (install deps → test → docker build → push to Docker Hub on `main`).
Persistence was proven by `docker compose down` / `up`: visit counter continued (3) and the stored note survived.

## Docker Hub
* Q3: https://hub.docker.com/r/2547124/visitor-notes (tags `1.0.0`, `latest`) – `docker pull 2547124/visitor-notes:1.0.0`
* Q2a: https://hub.docker.com/r/2547124/catsdogs (tags `3`, `latest`; `3` = Jenkins build #3) – `docker pull 2547124/catsdogs:3`

## Screenshots ([`screenshots/`](screenshots))
| File | Shows |
|---|---|
| `q1a-app-accessible-after-rolling-update.jpg` | Cats vs Dogs reachable on Kubernetes after the rolling update |
| `q2a-jenkins-pipeline-stage-view.jpg` | Jenkins stage view: build #1 failed → #2, #3 succeeded |
| `q2a-github-actions-cicd-run.jpg` | GitHub Actions `catsdogs-ci-cd` run (build-test, publish, deploy) |
| `q2a-app-accessible-after-pipeline-deploy.jpg` | App serving the pipeline-built version |
| `q2b-grafana-dashboard.jpg`, `q2b-prometheus-targets.jpg` | Grafana dashboard (CPU spike, outage dip) and Prometheus targets |
| `q3-github-pull-request-merged.jpg`, `q3-github-actions-workflow-success.jpg` | Merged PR #1 and the successful Q3 workflow |
| `q3-dockerhub-visitor-notes-tags.jpg`, `q2a-dockerhub-catsdogs-tags.jpg` | Docker Hub repositories with version tags |
| `q3-docker-compose-running-containers.jpg` | Real `docker compose ps` / curl output rendered in a terminal-style page (not a native terminal capture) |

### Terminal screenshots (real Terminal.app windows, commands in `terminal-demos/`)
| File | Shows |
|---|---|
| `terminal-q1a-1-deploy-status.png` | `kubectl get deployments / pods / svc`, CPU & memory requests/limits |
| `terminal-q1a-2-scale.png` | `kubectl scale ... --replicas=4`, rollout status, 4/4 pods |
| `terminal-q1a-3-rolling-update.png` | `kubectl set image` rolling update, rollout history, app answers HTTP 200 |
| `terminal-q2b-1-monitoring-stack.png` | Monitoring pods, Prometheus targets and alert rules |
| `terminal-q2b-2-alert-firing.png` | Outage simulated (scale to 0): `CatsDogsDown` firing in Prometheus, active in Alertmanager, notification received by the webhook |

## Not done / known gaps
* Docker Hub images were pushed manually (arm64 only, built on Apple Silicon); the CI publish jobs stay skipped until `DOCKERHUB_USERNAME`/`DOCKERHUB_TOKEN` repo secrets are added.
* Q1b has text evidence only (`evidence/q1b-*.txt`); the exam does not require screenshots for it.

## Q2b – Observed behaviour (brief explanation)
* **Baseline:** 4 pods `up=1`, no alerts.
* **CPU saturation** (`/api/burn`, `evidence/q2b-cpu-alert.txt`): one pod rose to ~0.2 cores (limit 0.25) while the others stayed ~0.005; `CatsDogsHighCPU` went pending → firing for that pod only and was delivered via Alertmanager to the webhook receiver. Note: *continuous* burning blocked Node's single event loop so even `/metrics` scrapes timed out and `CatsDogsPodDown` fired instead – a real symptom of overload, and the reason to set CPU limits and HPA in production.
* **Outage** (`kubectl scale --replicas=0`, `evidence/q2b-failure-simulation.txt`): the `up` series vanished, `absent(up==1)` made `CatsDogsDown` (critical) fire after the 20 s `for` window, Alertmanager grouped it and notified the receiver; on scale-up it resolved automatically (`status=resolved` ~1 min later).
* Grafana shows pods-available dropping to 0, request rate falling to 0, and per-pod CPU/memory series ending and restarting with new pod names.
