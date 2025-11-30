#!/bin/bash

# Personal Trackers - Kind Cluster Setup with Multi-node and Ingress
# Creates a production-like cluster: 1 control plane + 2 workers

set -e

CLUSTER_NAME="personal-trackers-v2"
KUBECONFIG_FILE="$HOME/.kube/config"

echo "☸️  Creating Kind Cluster: ${CLUSTER_NAME}"
echo "=========================================="

# Check if kind is installed
if ! command -v kind &> /dev/null; then
    echo "❌ kind is not installed. Please install it first:"
    echo "   # macOS"
    echo "   brew install kind"
    echo "   # Or download from: https://kind.sigs.k8s.io/docs/user/quick-start/#installation"
    exit 1
fi

# Check if kubectl is installed
if ! command -v kubectl &> /dev/null; then
    echo "❌ kubectl is not installed. Please install it first:"
    echo "   # macOS"
    echo "   brew install kubernetes-cli"
    exit 1
fi

# Delete existing cluster if it exists
if kind get clusters | grep -q "^${CLUSTER_NAME}$"; then
    echo "🗑️  Deleting existing cluster: ${CLUSTER_NAME}"
    kind delete cluster --name ${CLUSTER_NAME}
fi

echo "🔧 Creating kind cluster configuration..."

# Create kind cluster configuration
cat > /tmp/kind-config.yaml << 'EOF'
kind: Cluster
apiVersion: kind.x-k8s.io/v1alpha4
name: personal-trackers-v2
nodes:
- role: control-plane
  kubeadmConfigPatches:
  - |
    kind: InitConfiguration
    nodeRegistration:
      kubeletExtraArgs:
        node-labels: "ingress-ready=true"
  extraPortMappings:
  # HTTP Ingress
  - containerPort: 80
    hostPort: 8888
    protocol: TCP
  # HTTPS Ingress  
  - containerPort: 443
    hostPort: 8889
    protocol: TCP
  # NodePort range
  - containerPort: 30080
    hostPort: 30080
    protocol: TCP
  - containerPort: 30081  
    hostPort: 30081
    protocol: TCP
  - containerPort: 30082
    hostPort: 30082
    protocol: TCP
- role: worker
  labels:
    worker: "app-1"
- role: worker
  labels:
    worker: "app-2"
networking:
  apiServerAddress: "127.0.0.1"
  apiServerPort: 6443
  podSubnet: "10.244.0.0/16"
  serviceSubnet: "10.96.0.0/16"
EOF

echo "🚀 Creating cluster with 1 control plane + 2 workers..."
kind create cluster --config /tmp/kind-config.yaml --wait 300s

# Wait for cluster to be ready
echo "⏳ Waiting for cluster to be fully ready..."
kubectl wait --for=condition=Ready nodes --all --timeout=300s

echo "📊 Cluster Information:"
kubectl cluster-info --context kind-${CLUSTER_NAME}

echo ""
echo "🔍 Node Status:"
kubectl get nodes -o wide

# Install NGINX Ingress Controller
echo ""
echo "🌐 Installing NGINX Ingress Controller..."
kubectl apply -f https://raw.githubusercontent.com/kubernetes/ingress-nginx/main/deploy/static/provider/kind/deploy.yaml

# Wait for ingress controller to be ready
echo "⏳ Waiting for Ingress Controller to be ready..."
kubectl wait --namespace ingress-nginx \
  --for=condition=ready pod \
  --selector=app.kubernetes.io/component=controller \
  --timeout=300s

echo ""
echo "🎯 Getting worker node IPs for nip.io DNS..."

# Get node IPs
CONTROL_IP=$(docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' ${CLUSTER_NAME}-control-plane)
WORKER1_IP=$(docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' ${CLUSTER_NAME}-worker)
WORKER2_IP=$(docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' ${CLUSTER_NAME}-worker2)

echo "📍 Cluster Network Information:"
echo "   Control Plane: ${CONTROL_IP}"
echo "   Worker 1:      ${WORKER1_IP}"  
echo "   Worker 2:      ${WORKER2_IP}"

# Get host IP for nip.io
HOST_IP=$(ifconfig | grep "inet " | grep -v "127.0.0.1" | head -1 | awk '{print $2}')
echo "   Host Machine:  ${HOST_IP}"

echo ""
echo "🌐 Suggested nip.io DNS names:"
echo "   Task Manager:     tasks.${HOST_IP}.nip.io"
echo "   Financial:        finance.${HOST_IP}.nip.io"
echo "   Main App:         app.${HOST_IP}.nip.io"

# Create cluster info file
cat > cluster-info.txt << EOF
# Personal Trackers v2.0.0 - Kind Cluster Information
# Generated: $(date)

## Cluster Details
- Name: ${CLUSTER_NAME}
- Nodes: 1 control plane + 2 workers
- Ingress: NGINX (ready)

## Network Information
- Control Plane IP: ${CONTROL_IP}
- Worker 1 IP: ${WORKER1_IP}
- Worker 2 IP: ${WORKER2_IP}
- Host IP: ${HOST_IP}

## Access URLs (after deployment)
- Task Manager: http://tasks.${HOST_IP}.nip.io
- Financial Tracker: http://finance.${HOST_IP}.nip.io  
- Main App: http://app.${HOST_IP}.nip.io

## Port Mappings
- HTTP: localhost:80 → cluster:80
- HTTPS: localhost:443 → cluster:443
- NodePort: localhost:30080-30082 → cluster:30080-30082

## Kubectl Context
- Context: kind-${CLUSTER_NAME}
- Config: ${KUBECONFIG_FILE}

## Useful Commands
# Switch to this cluster
kubectl config use-context kind-${CLUSTER_NAME}

# View cluster status
kubectl get nodes
kubectl get pods -A

# Access applications (after deployment)
curl -H "Host: app.${HOST_IP}.nip.io" http://localhost
curl -H "Host: tasks.${HOST_IP}.nip.io" http://localhost
curl -H "Host: finance.${HOST_IP}.nip.io" http://localhost
EOF

echo ""
echo "✅ SUCCESS! Kind cluster '${CLUSTER_NAME}' is ready!"
echo ""
echo "📋 Cluster Summary:"
echo "   🎯 Name: ${CLUSTER_NAME}"
echo "   🖥️  Nodes: 3 (1 control + 2 workers)"
echo "   🌐 Ingress: NGINX Controller installed"
echo "   📁 Info saved to: cluster-info.txt"
echo ""
echo "🔄 Next Steps:"
echo "   1. Build and push Docker images: ./build-consolidated-images-fixed.sh"
echo "   2. Deploy applications: ./deploy-to-k8s.sh"
echo "   3. Access applications: ./access-apps.sh"
echo ""
echo "💡 Tips:"
echo "   - Use 'kubectl config use-context kind-${CLUSTER_NAME}' to switch to this cluster"
echo "   - Access via http://app.${HOST_IP}.nip.io (after deployment)"
echo "   - Check cluster-info.txt for detailed information"

# Clean up temporary files
rm -f /tmp/kind-config.yaml
