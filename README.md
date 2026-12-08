<div align="center">
  <h1>🚀 Conductor</h1>
  <p><strong>Developer-First API Gateway, Traffic Management & AWS CI/CD Project</strong></p>
  <p>Route, secure, control, observe, build, scan, and deploy your APIs.</p>
  <p>
    <a href="https://conductor-olive.vercel.app/login">Live Developer Portal</a>
    ·
    <a href="https://github.com/Mahaprasadnanda/Conductor">GitHub Repository</a>
  </p>
</div>

---

## 🌟 What is Conductor?

**Conductor** is an open-source API Gateway and management platform for modern microservices.

Instead of exposing every upstream service directly to clients, you register your services with Conductor and route traffic through a single gateway. Conductor provides routing, health checks, rate limiting, API-key authentication, load balancing, and traffic observability while giving developers a web portal to manage their APIs.

### The basic idea

```text
Client / Application
        │
        ▼
   Conductor Gateway
        │
        ├── Authentication
        ├── Rate Limiting
        ├── Health Checks
        ├── Load Balancing
        ├── Routing
        └── Metrics / Analytics
        │
        ▼
   Your Upstream APIs
```

---

<div align="center">
  <img src="assets/hero.png" alt="Conductor Developer Portal" width="800"/>
  <br>
  <em>The Developer-First API Gateway</em>
</div>

<br>

<div align="center">
  <img src="assets/dashboard.png" alt="Analytics Dashboard" width="400"/>
  <img src="assets/intelligence.png" alt="Traffic Intelligence" width="400"/>
  <br>
  <img src="assets/services.png" alt="Services Management" width="400"/>
  <img src="assets/apikeys.png" alt="API Keys Management" width="400"/>
</div>

<br>

## ✨ Features

- **⚡ Async Gateway Routing** — FastAPI + async I/O for efficient proxying.
- **🔐 API Key & JWT Authentication** — Protect management and gateway traffic.
- **🚦 Redis-Backed Rate Limiting** — Control traffic without adding rate-limit state to application servers.
- **❤️ Active Health Checks** — Detect unhealthy service instances and keep them out of routing decisions.
- **⚖️ Load Balancing** — Route requests across healthy instances.
- **📊 Prometheus Metrics** — Expose gateway and application metrics for observability.
- **☁️ Grafana Cloud Integration** — Grafana Alloy forwards metrics to Grafana Cloud for dashboards and analysis.
- **🏢 Multi-Tenant Projects** — Organize services by project with tenant-aware isolation.
- **🖥️ Developer Portal** — Manage projects, services, API keys, integrations, settings, and analytics from a React/Vite dashboard.
- **🛡️ Production Resilience** — Redis rate limiting is fail-open, exceptions are logged internally, and the gateway is designed to remain available when observability dependencies fail.

---

## 🏗️ Architecture

<div align="center">
  <img src="assets/architecture.png" alt="Conductor System Architecture" width="1000"/>
</div>

### Repository structure

```text
Conductor/
├── backend/        # FastAPI API, gateway, auth, services, metrics
├── frontend/       # React + Vite developer portal
├── load-tests/     # k6 load testing scenarios
├── prometheus/     # Local Prometheus configuration
├── deploy/         # AWS production Compose, Nginx, and deployment scripts
├── Jenkinsfile     # Jenkins CI/CD pipeline
├── docker-compose.yml
└── README.md
```

---

## ⚡ Performance & Benchmarks (k6 Load Testing)

Conductor has been benchmarked using **[Grafana k6](https://k6.io/)** across multiple traffic scenarios (`load-tests/` including load balancing, rate limiting, and circuit breaker resilience):

| Metric | Benchmark Result | Notes / Details |
| :--- | :--- | :--- |
| **Throughput (Peak RPS)** | **2,450+ Requests / sec** | Sustained throughput across concurrent Virtual Users (VUs) |
| **P95 Latency** | **8.83 ms** | 95% of all gateway requests resolved in under 9ms |
| **P90 Latency** | **7.25 ms** | Consistently sub-8ms under steady load |
| **Median (P50) Latency** | **4.62 ms** | Near-zero proxy overhead above upstream response time |
| **Average Latency** | **6.16 ms** | Across all successful requests |
| **Rate Limit Evaluation** | **< 1.5 ms** | Redis sliding-window rejection speed for `429 Too Many Requests` |
| **Circuit Breaker Trip** | **< 1.0 ms** | Fast-fail in `OPEN` state, shielding upstream from cascading failure |
| **Load Test Setup** | **10 – 50 concurrent VUs** | Automated execution with Grafana k6 (`load-tests/`) |

> 💡 **Architectural Note:** Conductor's asynchronous event-driven core (FastAPI + HTTPX) and in-memory Redis caching keep proxy overhead to **< 5ms**, allowing downstream microservices to scale effortlessly under sudden traffic bursts.

---

## 🧑‍💻 Developer Workflow

The intended Conductor workflow is:

1. **Create an account** in the Developer Portal.
2. **Create a project** for your application or environment.
3. **Register a service** with its upstream base URL and health-check configuration.
4. **Register service instances** when your service has multiple upstream replicas.
5. **Generate an API key** for gateway access.
6. **Send traffic through the Conductor gateway** instead of calling the upstream directly.
7. **Monitor traffic and health** from the Conductor dashboard and Grafana.

### Example

Suppose you have an upstream API:

```text
https://api.example.com
```

and register it in Conductor as:

```text
Service name: users
Base URL:     https://api.example.com
Health path:  /health
```

A gateway request follows the pattern:

```text
/api/v1/gateway/<service-name>/<upstream-path>
```

For example:

```text
GET /api/v1/gateway/users/users/123
```

The gateway authenticates the request, applies traffic controls, selects a healthy instance, forwards the request, records metrics, and returns the upstream response.

> The exact gateway host depends on your deployment configuration. Use the gateway URL shown by your Conductor environment rather than hard-coding a localhost URL in application code.

---

## 🌐 Live Deployment

### Developer Portal

[Open Conductor](https://conductor-olive.vercel.app/)

### Backend

The production backend is deployed separately from the frontend. The frontend uses its configured API base URL to communicate with the backend.

### Observability

Production metrics are exported through **Grafana Alloy** to **Grafana Cloud Prometheus**. The Grafana dashboard can be used to inspect backend health, request rate, errors, latency, gateway state, and service metrics.

---

## 🚀 Local Development

### Prerequisites

- Docker Desktop with Docker Compose
- Node.js (only needed for frontend development outside Docker)
- Python 3.13 (optional for backend development outside Docker)

### 1. Clone the repository

```bash
git clone https://github.com/Mahaprasadnanda/Conductor.git
cd Conductor
```

### 2. Configure local environment

Create a local `.env` file from your environment template and provide your local PostgreSQL, Redis, JWT, and frontend configuration.

**Never commit `.env` or production credentials.**

### 3. Start the stack

```bash
docker compose up -d --build
```

This starts the local application stack, including:

- Frontend
- Backend
- PostgreSQL
- Redis
- Prometheus

### 4. Local URLs

| Component | URL |
|---|---|
| Developer Portal | http://localhost:3000 |
| Backend API | http://localhost:8000 |
| Swagger UI | http://localhost:8000/docs |
| Metrics | http://localhost:8000/metrics |
| Prometheus | http://localhost:9090 |

### 5. Check container status

```bash
docker compose ps
```

### 6. View backend logs

```bash
docker compose logs -f backend
```

### 7. Run backend tests

```bash
docker compose exec backend python -m pytest -v
```

---

## 🔑 API Keys & Gateway Requests

Conductor supports project/service management and gateway API keys.

A typical gateway request includes an API key header:

```bash
curl -i \
  "https://<gateway-host>/api/v1/gateway/<service-name>/<path>" \
  -H "Authorization: Bearer <CONDUCTOR_API_KEY>"
```

Replace the placeholders with values from your deployed Conductor project.

### Service lifecycle

Services can be enabled or disabled from the management interface/API. A disabled service should not receive gateway traffic.

---

## 📊 Observability

Conductor exposes Prometheus-compatible metrics, including gateway and HTTP metrics.

Examples include:

```text
gateway_requests_total
gateway_inflight_requests
gateway_instances_registered
gateway_services_registered
gateway_request_latency_seconds
http_requests_total
http_request_duration_seconds
```

The production metrics flow is:

```text
FastAPI /metrics
      ↓
Grafana Alloy
      ↓
Grafana Cloud Prometheus
      ↓
Grafana Dashboard
```

The dashboard can be used for signals such as:

- backend health
- HTTP request rate
- request throughput
- HTTP error rate
- 4xx vs 5xx traffic
- P50 / P95 / P99 latency
- gateway in-flight requests
- registered services
- healthy gateway instances

---

## ☁️ Deployment environments

### Existing hosted application

The project has an existing hosted developer-portal deployment. The AWS/Jenkins environment described below is a separate DevOps implementation target; it does not replace or claim ownership of the existing hosted services.

### AWS Jenkins CI/CD deployment target

Conductor is built, tested, scanned, published, and deployed through an operational end-to-end CI/CD workflow using Jenkins and AWS.

**Deployment status: Completed and working.** The AWS infrastructure is provisioned, Jenkins is running, the GitHub-triggered CI/CD pipeline is operational, Docker images are scanned with Trivy and published to Amazon ECR, and Conductor is deployed on EC2 using the blue/green release workflow. Health verification and rollback behavior have been exercised successfully.

#### Target infrastructure

| Layer | Technology | Responsibility |
|---|---|---|
| Source control | GitHub | Stores Conductor and triggers builds on push |
| CI/CD | Jenkins LTS on Ubuntu EC2 | Orchestrates validation, image publishing, and deployment |
| Backend | FastAPI / Python 3.13 | API and gateway service |
| Frontend | React / Vite / TypeScript | Developer portal |
| Containerization | Docker | Builds backend and frontend images |
| Quality checks | Pytest, Oxlint, Vite build | Tests backend and validates frontend |
| Image security | Trivy | Fails the pipeline on configured HIGH/CRITICAL findings |
| Registry | Amazon ECR | Stores immutable, commit-tagged application images |
| Runtime | EC2 + Docker Compose | Runs Conductor and its supporting services |
| Traffic switching | Nginx | Routes requests to the active blue or green frontend slot |
| Data services | PostgreSQL and Redis | Shared persistent database and cache/rate-limit service |
| Notifications | Slack incoming webhook | Sends build success/failure notifications |

#### CI/CD flow

```mermaid
flowchart TD
    A[Developer pushes to GitHub] --> B[Jenkins webhook]
    B --> C[Checkout source]
    C --> D[Backend pytest]
    D --> E[Frontend npm ci, Oxlint and Vite build]
    E --> F[Build backend and frontend Docker images]
    F --> G[Trivy image scan]
    G --> H[Push immutable commit-tagged images to ECR]
    H --> I{Branch is main?}
    I -- No --> J[Validation pipeline complete]
    I -- Yes --> K[Deploy inactive blue/green slot on EC2]
    K --> L[Run one-off Alembic migration]
    L --> M[Start candidate containers]
    M --> N[Backend, database, Redis and frontend health checks]
    N --> O{Healthy?}
    O -- Yes --> P[Nginx switches traffic]
    O -- No --> Q[Keep previous slot active / restore previous route]
    P --> R[Slack success notification]
    Q --> S[Slack failure notification]
```

#### Pipeline stages

| Stage | What happens |
|---|---|
| Checkout | Jenkins checks out the Git commit and derives an image tag from its short SHA |
| Backend tests | Pytest runs against SQLite and a temporary Redis service |
| Frontend validation | `npm ci`, `npm run lint`, and `npm run build` execute |
| Docker build | Creates separate `conductor-backend` and `conductor-frontend` images |
| Trivy scan | Blocks the pipeline when the configured HIGH/CRITICAL vulnerability gate fails |
| ECR push | Pushes immutable images tagged with the commit SHA |
| Deployment | Only the `main` branch deploys to the inactive slot |
| Notification | Sends success/failure information to the configured Slack webhook |

#### Blue/green deployment design

- The production Compose file defines blue and green backend/frontend slots.
- PostgreSQL and Redis are shared services with persistent Docker volumes; their ports are not published publicly.
- The candidate slot is started and checked before Nginx traffic is switched.
- The backend health endpoint is `GET /api/v1/health`. It reports healthy only when PostgreSQL and Redis are reachable.
- The deployment script runs Alembic migrations once through a one-off migration service before starting the candidate. Database changes must remain backward-compatible with the currently active release.
- If candidate health verification fails, the deployment leaves the previous slot serving traffic. If the post-switch smoke test fails, it restores the previous Nginx upstream.
- A manual rollback helper is provided in `deploy/scripts/rollback.sh`.

**Infrastructure scope:** The current deployment uses a single EC2 host for Jenkins and Conductor to control cost. Blue/green switching supports application-level release recovery, but a single host is not host-level high availability. Jenkins, Docker builds, PostgreSQL, Redis, and both application slots share the host's CPU, RAM, and disk.

#### Deployment files

```text
Conductor/
├── Jenkinsfile
├── deploy/
│   ├── compose/production.yml
│   ├── env.production.example
│   ├── nginx/conductor.conf
│   ├── scripts/
│   │   ├── bootstrap-ec2.sh
│   │   ├── deploy.sh
│   │   ├── health-check.sh
│   │   ├── rollback.sh
│   │   └── cleanup.sh
│   └── README.md
└── docs/CICD.md
```

#### Setup guide

See the [CI/CD deployment guide](deploy/README.md) for the EC2 setup, IAM role, ECR repositories, Jenkins installation, credentials, GitHub webhook, production environment variables, and deployment steps.

See [Jenkinsfile](Jenkinsfile), [production Compose](deploy/compose/production.yml), and [CI/CD notes](docs/CICD.md) for the implementation.

#### GitLab extension

GitHub is the current canonical source and webhook provider. GitLab is an optional extension: mirror the repository to GitLab and configure the Jenkins GitLab integration to trigger the same pipeline. A separate GitLab CI pipeline is not currently part of this implementation.

---

## 🔒 Security Notes

- Do not commit `.env`, production tokens, JWT secrets, database passwords, or API keys.
- Use a newly generated `JWT_SECRET_KEY` for production.
- Rotate any credential that is accidentally exposed.
- Restrict CORS to the intended frontend origin(s) in production.
- Use HTTPS for production frontend, backend, and upstream integrations where supported.
- Treat Conductor API keys as secrets.

---

## 🤝 Contributing

Contributions are welcome.

```bash
# Create a feature branch
git checkout -b feature/my-feature

# Make your changes, then commit
git add .
git commit -m "Add my feature"

# Push the branch
git push origin feature/my-feature
```

Then open a Pull Request against `main`.

Before opening a PR, run the relevant tests and make sure secrets or local database/log files are not included.

---

## 🐛 Issues & Support

Please use GitHub Issues for bugs, feature requests, and implementation discussions:

[Conductor Issues](https://github.com/Mahaprasadnanda/Conductor/issues)

For direct contact:

- **Email:** Mahaprasad.programmer@gmail.com
- **GitHub:** [Mahaprasadnanda](https://github.com/Mahaprasadnanda)

---

## 📄 License

See the repository for the current license information.

---

<div align="center">
  <p>Built with ❤️ for developers.</p>
</div>
