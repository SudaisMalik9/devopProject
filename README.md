# Smart Auto Care — DevOps Phase-2 MVP & Automated CI/CD Platform

> **Your car, our responsibility** — End-to-end containerized mobile backend microservices, upgraded Flutter mobile application, Firebase Cloud Firestore database, Kubernetes orchestration, GitHub Actions CI/CD with Trivy scanning & live verification, and full-stack observability (Prometheus, Loki, Promtail, Grafana & Grafana Cloud Free Tier).

---

## 1. Project Overview

**Smart Auto Care** connects **Vehicle Owners**, **Workshops**, **Drivers**, and **Administrators** through a mobile-first vehicle maintenance and repair management platform.

This repository (`devopProject`) implements **DevOps Course Project Phase-2** using **100% free-tier tools and services**:

| Layer | Implementation | Free-Tier Resource |
|---|---|---|
| **Mobile Client** | Flutter Mobile Application (`/src/mobile_app`) — Android & iOS | Open-source Flutter SDK |
| **Backend Microservices** | Node.js + Express REST API (`/src/backend`) + Maintenance Worker (`/src/worker`) | Open-source Node 22 Alpine |
| **Database** | **Firebase Cloud Firestore** (`firebase-admin` + `firestore.rules` + composite indexes) | Firebase Spark Plan (Free) |
| **Containerization** | Multi-stage, non-root (`UID 1001`) Dockerfiles + single-command `docker-compose.yml` | Docker Engine / GHCR |
| **Container Registry** | GitHub Container Registry (`ghcr.io`) with `:latest` & `:sha-<short>` tags | Free unlimited public packages |
| **Orchestration & Live Hosting** | Kubernetes manifests (`/k8s`: Deployments, ClusterIP, NodePort, Ingress, HPA, ConfigMap, Secrets) + Render Blueprint (`render.yaml`) | Minikube / Kind / Docker K8s + Render Free Web Service |
| **CI/CD Pipeline** | GitHub Actions (`/.github/workflows/cicd.yml`): Lint -> Test -> Flutter CI -> Build -> Trivy Scan -> GHCR Push -> CD & Live `/health` Verification | 2,000 free runner mins/month |
| **Observability** | Prometheus (Metrics & Alert Rules) + Loki & Promtail (Centralized JSON Logging) + Pre-provisioned Grafana Dashboard + Grafana Cloud Alloy config | Self-hosted + Grafana Cloud Free Forever |

---

## 2. End-to-End DevOps Architecture

![Smart Auto Care End-to-End DevOps Architecture](docs/architecture-diagram.svg)

```mermaid
flowchart LR
  Mobile["Flutter Mobile App\n(Owner / Workshop / Driver / Admin)"] -->|HTTPS REST JSON| Ingress["K8s Ingress / NodePort\n& Render Cloud URL"]
  Dev["Developer PR\n(Feature Branch)"] --> GH["GitHub (devopProject)\nProtected main"]
  GH --> CI["GitHub Actions CI/CD\nLint -> Test -> Flutter CI -> Trivy -> Push -> Deploy"]
  CI --> GHCR["GHCR Registry\nbackend & worker images"]
  GHCR --> K8s["Kubernetes Cluster\n(smart-auto-care namespace)"]
  Ingress --> API["Backend API Deployment\n(2 Replicas, Non-Root :5000)"]
  API <--> Worker["Maintenance Worker\n(ClusterIP :5001)"]
  API <--> Firestore[("Firebase Cloud Firestore\nvehicles, workshops, bookings, reminders")]
  API -->|"/metrics"| Prom["Prometheus + Alert Rules"]
  Worker -->|"/metrics"| Prom
  API -->|JSON stdout| Promtail["Promtail"] --> Loki["Grafana Loki"]
  Worker -->|JSON stdout| Promtail
  Prom --> Grafana["Grafana Dashboard\n+ Grafana Cloud Free Tier"]
  Loki --> Grafana
```

---

## 3. Repository Structure

```text
devopProject/
├── .github/
│   ├── PULL_REQUEST_TEMPLATE.md       # Standard PR review checklist
│   └── workflows/
│       └── cicd.yml                   # Automated CI/CD pipeline (Test, Flutter CI, Trivy, GHCR, CD)
├── docker/
│   ├── backend.Dockerfile             # Multi-stage non-root Node 22 Alpine API container
│   └── worker.Dockerfile              # Multi-stage non-root Maintenance Worker container
├── docs/
│   └── architecture-diagram.svg       # High-resolution End-to-End Architecture Diagram
├── k8s/
│   ├── namespace.yaml                 # Dedicated smart-auto-care namespace
│   ├── configmap.yaml                 # Non-sensitive runtime configuration
│   ├── secret.example.yaml            # Kubernetes Secret template (no real secrets committed)
│   ├── backend-deployment.yaml        # 2 replicas, non-root, liveness/readiness probes, zero-downtime
│   ├── backend-service.yaml           # NodePort (:30080) external service
│   ├── worker-deployment.yaml         # Internal maintenance threshold scanner
│   ├── worker-service.yaml            # ClusterIP (:5001) internal service
│   ├── ingress.yaml                   # NGINX Ingress routing rules
│   ├── hpa.yaml                       # HorizontalPodAutoscaler (2–5 replicas)
│   └── monitoring/
│       └── observability-stack.yaml   # Prometheus + Loki + Grafana K8s manifests
├── monitoring/
│   ├── prometheus/
│   │   ├── prometheus.yml             # Scrape targets + Grafana Cloud remote_write template
│   │   └── alert-rules.yml            # Alert rule: HTTP 5xx error rate > 5% over 2m
│   ├── loki/
│   │   └── loki-config.yml            # Loki TSDB log aggregation config
│   ├── promtail/
│   │   └── promtail-config.yml        # Docker stdout/stderr JSON log shipper
│   ├── grafana/
│   │   ├── dashboards/
│   │   │   └── smart-auto-care-dashboard.json  # Exported 4-panel dashboard JSON
│   │   └── provisioning/
│   │       ├── datasources/datasources.yml
│   │       ├── dashboards/dashboards.yml
│   │       └── alerting/alerts.yml
│   └── grafana-cloud/
│       └── alloy-config.river         # Grafana Cloud Free Tier streaming config
├── src/
│   ├── backend/                       # Node.js Express API + Firebase Admin SDK + Prometheus + Pino
│   ├── worker/                        # Internal Maintenance Reminder Worker microservice
│   └── mobile_app/                    # Upgraded Smart Auto Care Flutter Mobile App (Mobile-only)
├── docker-compose.yml                 # Single-command local stack (API + Worker + Monitoring)
├── firebase.json                      # Firebase Firestore & Emulator config
├── firestore.rules                    # Production least-privilege Cloud Firestore Security Rules
├── firestore.indexes.json             # Composite Firestore query indexes
├── render.yaml                        # Render 1-click free container hosting blueprint
└── .env.example                       # Environment variable template (zero hardcoded secrets)
```

---

## 4. Quick Start & Setup Instructions

### 4.1 Local Full Stack in One Command (Docker Compose)

Run the Backend API, Maintenance Worker, Prometheus, Loki, Promtail, and pre-provisioned Grafana together:

```bash
cp .env.example .env
docker compose up --build
```

| Service | Local Endpoint | Notes |
|---|---|---|
| **Backend REST API** | `http://localhost:5000/health` | Returns live `App Version: v1.0.0` & DB mode |
| **Prometheus Metrics** | `http://localhost:5000/metrics` | Raw Prometheus instrumentation |
| **Maintenance Worker** | `http://localhost:5001/health` | Internal threshold scanner status |
| **Prometheus UI** | `http://localhost:9090` | Targets & Alert Rules |
| **Grafana Dashboard** | `http://localhost:3000` | Login `admin` / `smartautocare` (or anonymous viewer) |
| **Loki API** | `http://localhost:3100/ready` | Centralized log store |

### 4.2 Connect Firebase Cloud Firestore (Free Spark Tier)

1. Authenticate with the Firebase CLI and create a new project:
   ```bash
   npx -y firebase-tools@latest login
   npx -y firebase-tools@latest projects:create smart-auto-care-devops --display-name "Smart Auto Care"
   npx -y firebase-tools@latest use smart-auto-care-devops
   ```
2. Provision Firestore rules and composite indexes:
   ```bash
   npx -y firebase-tools@latest deploy --only firestore
   ```
3. Generate a Firebase Service Account JSON key from **Firebase Console -> Project Settings -> Service Accounts -> Generate new private key**.
4. Base64-encode the JSON key and set `FIREBASE_PROJECT_ID` and `FIREBASE_SERVICE_ACCOUNT_JSON` in your local `.env`, Kubernetes Secret (`smart-auto-care-secrets`), Render environment variables, or GitHub Repository Secrets — **never commit the key file**.
5. *(Optional)* To test with the local Firestore Emulator:
   ```bash
   npx -y firebase-tools@latest emulators:start --only firestore
   ```

### 4.3 Run the Smart Auto Care Flutter Mobile App

```bash
cd src/mobile_app
flutter pub get
flutter test

# Android Emulator (connects to local Docker API on 10.0.2.2:5000):
flutter run

# Point mobile app at your live Render/Koyeb HTTPS backend:
flutter run --dart-define=API_BASE_URL=https://smart-auto-care-api.onrender.com
```

> Inside the mobile app's Welcome Screen, tap the top-right **API Endpoint** icon to switch between local Docker and your live cloud HTTPS URL at runtime without rebuilding.

### 4.4 Deploy to Kubernetes (Minikube / Kind / Docker Desktop K8s / Civo)

```bash
kubectl apply -f k8s/namespace.yaml
kubectl apply -f k8s/configmap.yaml

# Create Kubernetes Secret for Firebase (optional — runs in demo fallback without it):
kubectl -n smart-auto-care create secret generic smart-auto-care-secrets \
  --from-literal=FIREBASE_PROJECT_ID="smart-auto-care-devops" \
  --from-literal=FIREBASE_SERVICE_ACCOUNT_JSON="<BASE64_SERVICE_ACCOUNT_JSON>"

kubectl apply -f k8s/backend-deployment.yaml
kubectl apply -f k8s/backend-service.yaml
kubectl apply -f k8s/worker-deployment.yaml
kubectl apply -f k8s/worker-service.yaml
kubectl apply -f k8s/ingress.yaml
kubectl apply -f k8s/hpa.yaml

# Optional: Deploy Prometheus, Loki & Grafana directly into Kubernetes
kubectl apply -f k8s/monitoring/observability-stack.yaml

# Verify pods and services
kubectl -n smart-auto-care get pods,svc,hpa
```

### 4.5 Deploy Live Public HTTPS Endpoint (Render Free Tier)

1. Go to [Render Dashboard](https://dashboard.render.com) -> **New + -> Blueprint** and select `SudaisMalik9/devopProject`.
2. Render automatically reads `render.yaml` (`docker/backend.Dockerfile`, `/health` check).
3. Add `FIREBASE_PROJECT_ID` and `FIREBASE_SERVICE_ACCOUNT_JSON` in Render's Environment tab.
4. Copy the Render **Deploy Hook URL** and live **HTTPS URL**, then add them as GitHub Repository Secrets (`DEPLOY_HOOK_URL` and `LIVE_APP_URL`) so every merge to `main` auto-deploys and runs the automated `/health` verification check.

---

## 5. REST API Documentation

Base URL: `http://localhost:5000` (or your live Render/K8s endpoint)

| Method | Endpoint | Description |
|---|---|---|
| `GET` | `/` | Service metadata, live `App Version`, database mode & endpoint map |
| `GET` | `/health` | **Liveness probe & Task 2.5 Live Verification endpoint** (`appVersion`, `database`, `uptimeSeconds`) |
| `GET` | `/ready` | Kubernetes readiness probe |
| `GET` | `/api/version` | Current version banner, environment & commit SHA |
| `GET` | `/metrics` | Prometheus metrics scrape endpoint (`http_requests_total`, P95/P99 latency histograms, CPU/memory, business gauges) |
| `GET` | `/api/vehicles` | List vehicles (supports `?ownerId=` and `?search=`) |
| `POST` | `/api/vehicles` | Register a vehicle in Firebase Cloud Firestore |
| `PATCH` | `/api/vehicles/:id` | Update vehicle mileage or specs |
| `DELETE` | `/api/vehicles/:id` | Remove a vehicle |
| `GET` | `/api/workshops` | Discover verified workshops (supports `?search=` and `?service=`) |
| `POST` | `/api/workshops` | Add a workshop (Admin) |
| `GET` | `/api/bookings` | List service bookings & repair jobs (supports `?status=`, `?workshopId=`, `?driver=`) |
| `POST` | `/api/bookings` | Book a service appointment |
| `PATCH` | `/api/bookings/:id/status` | Transition job status (`Pending -> Confirmed -> Picked Up -> In Progress -> Completed`), assign driver & issue invoice |
| `GET` | `/api/reminders` | List vehicle maintenance reminders |
| `POST` | `/api/reminders` | Schedule a maintenance reminder |
| `PATCH` | `/api/reminders/:id` | Mark reminder completed |
| `GET` | `/api/dashboard/summary` | Aggregated KPI statistics across all 4 roles |
| `POST` | `/api/dashboard/simulate-error` | Controlled HTTP 500 trigger for testing Prometheus 5xx alert rules & Loki error logs |

---

## 6. Mandatory Live CI/CD Verification Protocol (Task 2.5)

1. **Baseline Check**: Open `GET <LIVE_APP_URL>/health` (and the Smart Auto Care mobile app Welcome Screen). Verify it displays:
   ```json
   { "status": "ok", "appVersion": "App Version: v1.0.0" }
   ```
2. **Code Modification**: On a feature branch, update `DEFAULT_APP_VERSION` in `src/backend/src/config/version.js` (and `localAppVersion` in `src/mobile_app/lib/config/app_config.dart`) to:
   ```text
   v1.0.1 - Live Change Verified
   ```
3. **Automated Pipeline**: Open a Pull Request -> merge to `main`. Watch GitHub Actions automatically execute:
   `lint-and-test -> mobile-ci -> build-and-scan (Trivy) -> push-registry (GHCR) -> deploy & live verify`.
4. **Live Verification**: Refresh `GET <LIVE_APP_URL>/health` (and pull-to-refresh on the Flutter mobile app). The response immediately displays `"appVersion": "App Version: v1.0.1 - Live Change Verified"` with zero manual restarts.

---

## 7. Observability, Alerting & Grafana Cloud Free Tier

- **Grafana Dashboard JSON**: `monitoring/grafana/dashboards/smart-auto-care-dashboard.json` (auto-provisioned in Docker Compose and directly importable into **Grafana Cloud Free Forever**).
- **Mandatory Panels Included**:
  - **(a)** HTTP Request Rate & Latency (P95 / P99)
  - **(b)** HTTP 5xx Error Rate (%) with 5% alert threshold
  - **(c)** System CPU & Memory Consumption
  - **(d)** Live Loki Centralized Log Stream search panel (`{service=~"smart-auto-care.*"}`)
- **Automated Alert Rule**: Configured in both Prometheus (`monitoring/prometheus/alert-rules.yml`) and Grafana (`monitoring/grafana/provisioning/alerting/alerts.yml`) to fire `HighHttp5xxErrorRate` when 5xx errors exceed **5% over 2 minutes**.
- **Testing the Alert Live**: Send repeated requests to `POST http://localhost:5000/api/dashboard/simulate-error` and observe the 5xx spike, Loki error logs, and `PENDING -> FIRING` alert state in Prometheus/Grafana.
- **Grafana Cloud Free Tier**: Configure `monitoring/grafana-cloud/alloy-config.river` or uncomment `remote_write` / Loki client URLs in `monitoring/prometheus/prometheus.yml` and `monitoring/promtail/promtail-config.yml` using your Grafana Cloud Free Forever credentials.

---

## 8. GitHub Secrets Configuration

Add these secrets under **Repository Settings -> Secrets and variables -> Actions**:

| Secret Name | Purpose | Required For |
|---|---|---|
| `DEPLOY_HOOK_URL` | Render / Koyeb deploy hook URL | Automatic live cloud CD |
| `LIVE_APP_URL` | Public HTTPS URL (e.g. `https://smart-auto-care-api.onrender.com`) | Automated post-deploy `/health` verification |
| `KUBE_CONFIG_DATA` | Base64-encoded `~/.kube/config` | Automatic Kubernetes cluster rollout |

*(GHCR image publishing uses the built-in `GITHUB_TOKEN` automatically.)*

---

## 9. Demo Video Recording Checklist (3–5 Mins)

1. Show the Smart Auto Care Flutter Mobile App interacting with the live Firebase-backed API (register vehicle, browse workshops, book service, update job status).
2. Show the live `/health` endpoint rendering `App Version: v1.0.0`.
3. Create a branch/PR updating `version.js` to `v1.0.1 - Live Change Verified` and merge to `main`.
4. Show the GitHub Actions CI/CD pipeline executing (`lint-and-test`, `mobile-ci`, `build-and-scan` with Trivy, `push-registry` to GHCR, `deploy`).
5. Refresh the live `/health` endpoint and mobile app to prove zero-downtime update to `App Version: v1.0.1 - Live Change Verified`.
6. Open Grafana showing live Prometheus request/latency/CPU/memory graphs, trigger `POST /api/dashboard/simulate-error`, and inspect live Loki JSON logs & alert rule evaluation.

---

## 10. Team Member Contributions

- **Sudais Malik** ([@SudaisMalik9](https://github.com/SudaisMalik9)) — Project Lead, DevOps Architecture, CI/CD Pipeline (GitHub Actions + GHCR + Trivy), Kubernetes Orchestration, Firebase Cloud Firestore Integration
- **Mustafa Tahir** ([@mustafatahir113](https://github.com/mustafatahir113)) — Smart Auto Care Flutter Mobile Application, Full-Stack Observability (Prometheus, Loki, Promtail, Grafana Dashboards & Alerting)
- **Salman Yousafzai** ([@salmanak20](https://github.com/salmanak20)) — Smart Auto Care Mobile Backend REST API, Maintenance Worker Microservice, Docker Containerization & Automated Testing
