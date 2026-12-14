# ETE DevOps (MCA523-5)

Name: Joshua George Philip  |  Reg No: 2547124

| Folder | Question | Contents |
|---|---|---|
| `app/` | shared | Cats vs Dogs Node.js app, Dockerfile, tests |
| `q1a-kubernetes/` | 1a | Deployment and Service YAML |
| `q1b-jobs-config-helm/` | 1b | Job, CronJob, ConfigMap, Secret, Helm chart |
| `q2a-cicd/` | 2a | Jenkinsfile, Jenkins setup, local pipeline script |
| `.github/workflows/` | 2a, 3 | `cicd.yml` (Cats vs Dogs), `q3-nodejs-ci.yml` (Node.js app) |
| `q2b-monitoring/` | 2b | Prometheus, Alertmanager, Grafana configs and k8s manifests |
| `q3-nodejs-compose/` | 3 | Node.js + MongoDB app, Dockerfile, docker-compose.yml |

## Docker Hub
- https://hub.docker.com/r/2547124/catsdogs (tags `3`, `latest`)
- https://hub.docker.com/r/2547124/visitor-notes (tags `1.0.0`, `latest`)

## Quick start
```bash
# Q1a / Q1b
kubectl apply -f q1a-kubernetes/
helm install catsdogs q1b-jobs-config-helm/helm/catsdogs -n catsdogs-helm --create-namespace

# Q2a - Jenkins at http://localhost:8081
./q2a-cicd/jenkins/start.sh

# Q2b
./q2b-monitoring/deploy.sh

# Q3
cd q3-nodejs-compose && docker compose up -d --build
```
