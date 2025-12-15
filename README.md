# e2e-k3d-dind-observability

Complete setup of local Kubernetes using k3d in a Docker container, including traffic routing based on path from localhost domain to microservice applications. This project also includes installation of Prometheus and Grafana for observability.

## Overview

This project provides an end-to-end setup for running a microservices application with observability stack in a local Kubernetes environment. It uses:

- **k3d**: Lightweight Kubernetes distribution running in Docker
- **Docker-in-Docker (DinD)**: Enables building Docker images inside a container
- **Helm**: Package manager for Kubernetes deployments
- **Traefik**: Ingress controller for path-based routing
- **Prometheus**: Metrics collection and monitoring
- **Grafana**: Visualization and dashboards
- **FastAPI**: Python web framework for the wiki service
- **PostgreSQL**: Database for the application

## Architecture

```
┌─────────────────────────────────────────────────────────┐
│  Docker Container (docker:dind)                         │
│  ┌───────────────────────────────────────────────────┐  │
│  │  k3d Cluster (wiki-cluster)                      │  │
│  │  ┌─────────────────────────────────────────────┐ │  │
│  │  │  Traefik Ingress (port 8080:80)            │ │  │
│  │  └─────────────────────────────────────────────┘ │  │
│  │                                                   │  │
│  │  ┌──────────────┐  ┌──────────────┐            │  │
│  │  │  FastAPI     │  │  PostgreSQL  │            │  │
│  │  │  Service     │  │  Database    │            │  │
│  │  └──────────────┘  └──────────────┘            │  │
│  │                                                   │  │
│  │  ┌──────────────┐  ┌──────────────┐            │  │
│  │  │  Prometheus  │  │  Grafana     │            │  │
│  │  │  (Metrics)   │  │  (Dashboards)│            │  │
│  │  └──────────────┘  └──────────────┘            │  │
│  └───────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────┘
```

## Components

### 1. Wiki Service (FastAPI)
- RESTful API for managing users and posts
- Exposes Prometheus metrics at `/metrics`
- Connects to PostgreSQL database
- Endpoints:
  - `POST /users` - Create a new user
  - `POST /posts` - Create a new post
  - `GET /user/{id}` - Get user by ID
  - `GET /posts/{id}` - Get post by ID
  - `GET /metrics` - Prometheus metrics endpoint

### 2. PostgreSQL Database
- Stores user and post data
- Configured via ConfigMap and Secrets

### 3. Prometheus
- Scrapes metrics from the FastAPI service
- Configurable scrape intervals
- Accessible via port-forward or through Grafana

### 4. Grafana
- Pre-configured with Prometheus datasource
- Accessible at `http://localhost:8080/grafana/`
- Custom dashboards can be provisioned via ConfigMaps

### 5. Traefik Ingress
- Routes traffic based on path:
  - `/grafana` → Grafana service
  - `/` → FastAPI service
- Exposes services on `localhost:8080`

## Prerequisites

- Docker installed and running
- Sufficient resources (at least 4GB RAM recommended)

## Quick Start

### 1. Build and Run the Container

```bash
docker build -t e2e-k3d-dind-observability .
docker run -d --privileged --name k3d-wiki-setup -p 8080:8080 e2e-k3d-dind-observability
```

The container will:
1. Start Docker daemon (DinD)
2. Create a k3d cluster named `wiki-cluster`
3. Build the wiki-service Docker image
4. Import the image into the k3d cluster
5. Deploy all services using Helm

### 2. Verify Deployment

Check if all pods are running:

```bash
docker exec -it k3d-wiki-setup kubectl get pods -A
```

You should see pods for:
- FastAPI service (2 replicas)
- PostgreSQL
- Prometheus
- Grafana
- Traefik (k3d loadbalancer)

### 3. Access Services

- **FastAPI Service**: http://localhost:8080/
- **Grafana**: http://localhost:8080/grafana/
  - Default credentials: `admin` / `admin` (change on first login)
- **Prometheus**: Access via port-forward:
  ```bash
  docker exec -it k3d-wiki-setup kubectl port-forward svc/wiki-service-prometheus 9090:9090
  ```
  Then access at: http://localhost:9090

## Project Structure

```
e2e-k3d-dind-observability/
├── Dockerfile                 # Main container with k3d, kubectl, helm
├── entrypoint.sh             # Entrypoint script that starts Docker daemon
├── initiate.sh               # Script that creates cluster and deploys services
├── README.md                 # This file
├── wiki-service/             # FastAPI application
│   ├── Dockerfile            # FastAPI service container
│   └── FastApiService/       # Python application code
│       ├── app/
│       │   ├── main.py       # FastAPI routes and endpoints
│       │   ├── database.py   # Database connection
│       │   ├── models.py     # SQLAlchemy models
│       │   ├── schemas.py    # Pydantic schemas
│       │   └── metrics.py    # Prometheus metrics
│       └── pyproject.toml    # Python dependencies
└── wiki-chart/               # Helm chart
    ├── Chart.yaml            # Chart metadata
    ├── values.yaml           # Configuration values
    └── templates/            # Kubernetes manifests
        ├── fastapi-*.yaml    # FastAPI deployment, service, config
        ├── postgres-*.yaml   # PostgreSQL deployment, service, config
        ├── prometheus-*.yaml # Prometheus deployment, service, config
        ├── grafana-*.yaml    # Grafana deployment, service, config
        └── traefik-ingress.yaml # Ingress routing rules
```

## Configuration

### Helm Values (`wiki-chart/values.yaml`)

Key configuration options:

- **FastAPI**:
  - `replicaCount`: Number of FastAPI pod replicas (default: 2)
  - `image_name`: Docker image name for the service
  - `metrics.enabled`: Enable Prometheus metrics (default: true)
  - `metrics.path`: Metrics endpoint path (default: `/metrics`)

- **PostgreSQL**:
  - `image.tag`: PostgreSQL version (default: "15")
  - `envConfig`: Database configuration (non-sensitive)
  - `envSecret`: Database credentials (sensitive)

- **Prometheus**:
  - `image.tag`: Prometheus version (default: latest)
  - `service.port`: Service port (default: 9090)

- **Grafana**:
  - `image.tag`: Grafana version (default: latest)
  - `service.port`: Service port (default: 3000)
  - `envConfig.GF_SERVER_ROOT_URL`: Configured for sub-path routing

## Usage Examples

### Create a User

```bash
curl -X POST http://localhost:8080/users \
  -H "Content-Type: application/json" \
  -d '{"name": "John Doe"}'
```

### Create a Post

```bash
curl -X POST http://localhost:8080/posts \
  -H "Content-Type: application/json" \
  -d '{"user_id": 1, "content": "Hello, World!"}'
```

### Get User by ID

```bash
curl http://localhost:8080/user/1
```

### Get Post by ID

```bash
curl http://localhost:8080/posts/1
```

### View Metrics

```bash
curl http://localhost:8080/metrics
```

## Monitoring

### Prometheus Metrics

The FastAPI service exposes the following custom metrics:
- `users_created_total`: Counter for total users created
- `posts_created_total`: Counter for total posts created

### Accessing Prometheus UI

1. Port-forward the Prometheus service:
   ```bash
   docker exec -it k3d-wiki-setup kubectl port-forward svc/wiki-service-prometheus 9090:9090
   ```

2. Open http://localhost:9090 in your browser

3. Query metrics, for example:
   - `users_created_total`
   - `posts_created_total`

### Grafana Dashboards

1. Access Grafana at http://localhost:8080/grafana/
2. Login with default credentials (`admin`/`admin`)
3. The Prometheus datasource is pre-configured
4. Create or import dashboards to visualize metrics

## Troubleshooting

### Check Pod Status

```bash
docker exec -it k3d-wiki-setup kubectl get pods
```

### View Pod Logs

```bash
# FastAPI service logs
docker exec -it k3d-wiki-setup kubectl logs -l app=fastapi

# PostgreSQL logs
docker exec -it k3d-wiki-setup kubectl logs -l app=postgres

# Prometheus logs
docker exec -it k3d-wiki-setup kubectl logs -l app=prometheus

# Grafana logs
docker exec -it k3d-wiki-setup kubectl logs -l app=grafana
```

### Check Services

```bash
docker exec -it k3d-wiki-setup kubectl get svc
```

### Check Ingress

```bash
docker exec -it k3d-wiki-setup kubectl get ingress
```

### Restart Deployment

If you need to restart the deployment:

```bash
docker exec -it k3d-wiki-setup helm upgrade wiki-service wiki-chart/
```

### Clean Up

To remove everything:

```bash
# Stop and remove the container
docker stop k3d-wiki-setup
docker rm k3d-wiki-setup

# Remove the k3d cluster (if still exists)
k3d cluster delete wiki-cluster
```

## Development

### Modifying the FastAPI Service

1. Make changes to files in `wiki-service/FastApiService/`
2. Rebuild the Docker image:
   ```bash
   docker exec -it k3d-wiki-setup docker build -t wiki-service:latest wiki-service/
   ```
3. Import the new image:
   ```bash
   docker exec -it k3d-wiki-setup k3d image import wiki-service:latest -c wiki-cluster
   ```
4. Restart the deployment:
   ```bash
   docker exec -it k3d-wiki-setup kubectl rollout restart deployment/wiki-service-fastapi
   ```

### Modifying Helm Chart

1. Edit files in `wiki-chart/templates/` or `wiki-chart/values.yaml`
2. Upgrade the Helm release:
   ```bash
   docker exec -it k3d-wiki-setup helm upgrade wiki-service wiki-chart/
   ```

## Notes

- The container runs with `--privileged` flag to enable Docker-in-Docker
- Port 8080 is mapped from the container to access services via Traefik
- All services are deployed in the `default` namespace
- The k3d cluster uses Traefik as the default ingress controller
- Grafana is configured to work behind a reverse proxy with sub-path routing

## License

[Add your license here]
