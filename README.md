# Personal Trackers v3.0.0

> **Production-Ready Kubernetes Application** - Personal task management and financial tracking with subdomain routing

[![Status](https://img.shields.io/badge/Status-Production%20Ready-green)](https://github.com)
[![Version](https://img.shields.io/badge/Version-3.0.0-blue)](https://github.com)
[![Kubernetes](https://img.shields.io/badge/Kubernetes-1.25+-blue)](https://kubernetes.io)
[![Docker](https://img.shields.io/badge/Docker-Multi--arch-blue)](https://docker.com)

## Overview

A fully containerized personal tracking system with **task management** and **financial tracking** capabilities. Features intelligent subdomain-based routing, enterprise-grade Kubernetes deployment, and a streamlined 2-container architecture.

### Key Features

- **Tasks Manager**: Complete task management with priorities, categories, and status tracking
- **Financial Tracker**: Personal finance management with accounts, transactions, and budgets
- **Intelligent Routing**: Automatic subdomain-based application routing (`tasks.*`, `finance.*`)
- **Kubernetes Native**: Production-ready with auto-scaling, health checks, and high availability
- **Optimized Images**: Pre-built multi-architecture Docker images on Docker Hub
- **Easy Deployment**: One-command setup with comprehensive automation

## Architecture

### Consolidated Multi-Service Design
```
┌─────────────────────────────────────────┐
│ Nginx Reverse Proxy (Port 80)          │ ← Entry Point
├─────────────────────────────────────────┤
│ Task Manager         │ Finance App      │ ← Frontend Apps
│ /                    │ /finance         │
├─────────────────────────────────────────┤
│ Task API (5000)      │ Finance API      │ ← Backend APIs  
│                      │ (5001)           │
└─────────────────────────────────────────┘
                    ⬇️
┌─────────────────────────────────────────┐
│ MySQL 8.0 Database (Port 3306)         │ ← Data Layer
├─────────────────────────────────────────┤
│ task_manager_db     │ financial_db      │
└─────────────────────────────────────────┘
```

### Docker Images
- **Application**: `msreekanth02/personal-trackers-app:3.0.0` (~350MB)
- **Database**: `msreekanth02/personal-trackers-database:3.0.0` (~420MB)

## Screenshots

### Task Manager Application
![Task Manager Frontend](screenshots/Task-Manager-app-frontend.png)
*Complete task management interface with priority levels, categories, and status tracking*

### Financial Tracker Application  
![Finance Tracker Frontend](screenshots/Finance-Tracker-app-frontend.png)
*Personal finance management with accounts, transactions, and budget overview*

## Quick Start

### Prerequisites
- [Docker](https://docker.com) 20.10+
- [kind](https://kind.sigs.k8s.io) (Kubernetes in Docker)
- [kubectl](https://kubernetes.io/docs/tasks/tools/) (Kubernetes CLI)
- 4GB RAM minimum (8GB recommended)

### One-Command Deployment

```bash
# Clone and deploy
git clone <repository-url>
cd personal-trackers

# Complete setup (creates cluster + deploys apps)
./setup-kind-cluster.sh && ./deploy-to-k8s.sh && ./access-apps.sh

# Validate deployment
./validate-deployment.sh
```

### Manual Step-by-Step

```bash
# 1. Create Kubernetes cluster
./setup-kind-cluster.sh

# 2. Deploy applications  
./deploy-to-k8s.sh

# 3. Get access information
./access-apps.sh
```

## Application Access

### Working Access Methods

#### **NodePort (Recommended for Local)**
- **Main Application**: http://localhost:30080
- **Health Check**: http://localhost:30080/health
- **Task Manager**: http://localhost:30080/ 
- **Financial Tracker**: http://localhost:30080/finance

#### **Subdomain Routing (nip.io)**
Replace `HOST_IP` with your machine's IP address:
- **Task Manager**: http://tasks.HOST_IP.nip.io:30080
- **Financial Tracker**: http://finance.HOST_IP.nip.io:30080
- **Main App**: http://app.HOST_IP.nip.io:30080

#### **Port Forwarding**
```bash
# Forward service port for development
kubectl port-forward -n personal-trackers service/personal-trackers-app-service 8080:80
# Access at: http://localhost:8080
```

### Subdomain Routing Logic
The nginx reverse proxy automatically routes requests:
- `tasks.*` or `app.*` → **Tasks Manager** 
- `finance.*` → **Financial Tracker**
- Default (localhost, IP) → **Tasks Manager**

## Project Structure

```
personal-trackers/
├── README.md                           # This documentation
├── LICENSE                             # MIT License
├── build-consolidated-images-fixed.sh  # Build & push Docker images
├── deploy-to-k8s.sh                   # Main deployment script
├── access-apps.sh                     # Access helper script  
├── validate-deployment.sh             # Deployment validation
├── setup-kind-cluster.sh              # Cluster creation
├── nginx.conf                         # Reference nginx config
└── resources/                         # Kubernetes manifests
    ├── namespace.yaml                    # Kubernetes namespace
    ├── secret.yaml                       # MySQL credentials
    ├── configmap-app-config.yaml         # Application config
    ├── configmap-nginx.yaml             # Nginx configuration
    ├── persistentvolumeclaim.yaml        # Database storage
    ├── serviceaccount.yaml               # Service account
    ├── deployment-mysql.yaml             # MySQL deployment
    ├── deployment-app.yaml               # Application deployment
    ├── services.yaml                     # All services
    ├── ingress.yaml                      # Ingress rules
    ├── horizontalpodautoscaler.yaml      # Auto-scaling
    └── poddisruptionbudget.yaml          # High availability
```

## Kubernetes Configuration

### Core Resources Deployed

| Resource Type | Count | Purpose |
|---------------|-------|---------|
| **Namespace** | 1 | Isolation (`personal-trackers`) |
| **Deployments** | 2 | MySQL (1 replica) + App (3 replicas) |
| **Services** | 3 | ClusterIP, NodePort, MySQL service |
| **ConfigMaps** | 2 | App config + Nginx config |
| **Secrets** | 1 | MySQL credentials |
| **PVC** | 1 | Persistent MySQL storage (5Gi) |
| **Ingress** | 1 | Subdomain routing rules |
| **HPA** | 1 | Auto-scaling (3-10 replicas) |
| **PDB** | 1 | High availability (min 2 pods) |

### Production Features

**High Availability**
- 3+ application replicas with anti-affinity
- Pod Disruption Budget (minimum 2 available)
- Rolling updates with zero downtime
- Persistent storage for database

**Auto-Scaling** 
- Horizontal Pod Autoscaler (3-10 replicas)
- CPU-based scaling (70% threshold)
- Memory-based scaling (80% threshold)

**Security & Monitoring**
- Kubernetes Secrets for credentials
- Health checks and readiness probes  
- Resource limits and requests
- Security contexts and RBAC ready

## Development & Operations

### Building Images
```bash
# Build and push new versions
./build-consolidated-images-fixed.sh
```

### Monitoring
```bash
# Comprehensive validation
./validate-deployment.sh

# Check pod status
kubectl get pods -n personal-trackers

# View application logs
kubectl logs -f deployment/personal-trackers-app -n personal-trackers

# Monitor resource usage
kubectl top pods -n personal-trackers

# Check all resources
kubectl get all -n personal-trackers
```

### Scaling
```bash
# Manual scaling
kubectl scale deployment/personal-trackers-app --replicas=5 -n personal-trackers

# Auto-scaling is already configured (3-10 replicas based on CPU/memory)
```

### Database Access
```bash
# Connect to MySQL database
kubectl exec -it deployment/mysql-database -n personal-trackers -- mysql -u tracker_user -p

# Check database status
kubectl logs deployment/mysql-database -n personal-trackers
```

## Troubleshooting

### Common Issues & Solutions

**Pods not starting**
```bash
kubectl describe pods -n personal-trackers
kubectl logs -f deployment/personal-trackers-app -n personal-trackers
```

**Database connection issues**
```bash
kubectl logs deployment/mysql-database -n personal-trackers
kubectl exec -it deployment/mysql-database -n personal-trackers -- mysql -u root -p
```

**Application not accessible**
```bash
# Check services
kubectl get svc -n personal-trackers

# Test health endpoint
curl http://localhost:30080/health

# Check NodePort service
kubectl get svc personal-trackers-nodeport -n personal-trackers
```

**Clean restart**
```bash
# Delete and redeploy
kubectl delete namespace personal-trackers
./deploy-to-k8s.sh
```

## Version History

### v3.0.0 (Current) - Production Ready
- **Fixed heading**: "Daily Todo App" → "Tasks Manager" 
- **Corrected subdomain routing**: Fixed nginx regex patterns
- **Database configuration**: PostgreSQL → MySQL with proper health probes
- **Container startup**: Fixed shell compatibility and entrypoint issues
- **Manifest organization**: Split monolithic YAML into 12 individual files
- **Enhanced reliability**: ConfigMap overrides, proper error handling
- **Complete documentation**: Comprehensive setup and troubleshooting guides

### v2.0.0 - Consolidated Architecture
- Consolidated from 6 images to 2 images (60% reduction)
- Added subdomain-based routing capabilities
- Implemented Kubernetes production features
- Pre-built images on Docker Hub

### v1.0.0 - Initial Release  
- Basic microservices architecture
- Individual container images
- Core task and financial management

## API Testing

### Task Manager API
```bash
# Get all tasks
curl http://localhost:30080/api/tasks

# Create new task
curl -X POST http://localhost:30080/api/tasks \
  -H "Content-Type: application/json" \
  -d '{"title":"Test Task","description":"API Test","priority":"high"}'
```

### Financial Tracker API
```bash
# Get all accounts  
curl http://localhost:30080/api/accounts

# Create new account
curl -X POST http://localhost:30080/api/accounts \
  -H "Content-Type: application/json" \
  -d '{"name":"Test Account","type":"checking","balance":1000}'
```

## Cleanup

### Remove Application
```bash
kubectl delete namespace personal-trackers
```

### Remove Kind Cluster
```bash
kind delete cluster --name personal-trackers-v2
```

### Remove Docker Images
```bash
docker rmi msreekanth02/personal-trackers-app:3.0.0
docker rmi msreekanth02/personal-trackers-database:3.0.0
```

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## Support

**Quick Commands**
- **Deploy**: `./deploy-to-k8s.sh`
- **Access**: `./access-apps.sh` 
- **Logs**: `kubectl logs -f deployment/personal-trackers-app -n personal-trackers`
- **Status**: `kubectl get all -n personal-trackers`
- **Health**: `curl http://localhost:30080/health`

**Current Status**: **PRODUCTION READY**  
**Version**: **3.0.0**  
**Last Updated**: **November 30, 2025**

---

**Ready to deploy?** Run: `./setup-kind-cluster.sh && ./deploy-to-k8s.sh`