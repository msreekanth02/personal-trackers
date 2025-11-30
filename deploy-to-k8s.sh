#!/bin/bash

# Personal Trackers v3.0.0 - Complete Deployment and Test Script
# Deploys consolidated architecture to kind cluster with nip.io DNS

set -e

CLUSTER_NAME="personal-trackers-v2"
NAMESPACE="personal-trackers"

echo "🚀 Deploying Personal Trackers v3.0.0"
echo "====================================="

# Check prerequisites
echo "🔍 Checking prerequisites..."

if ! command -v kubectl &> /dev/null; then
    echo "❌ kubectl is not installed"
    exit 1
fi

if ! command -v kind &> /dev/null; then
    echo "❌ kind is not installed"
    exit 1
fi

if ! command -v docker &> /dev/null; then
    echo "❌ docker is not installed"
    exit 1
fi

# Check if cluster exists
if ! kind get clusters | grep -q "^${CLUSTER_NAME}$"; then
    echo "❌ Kind cluster '${CLUSTER_NAME}' not found"
    echo "   Please run: ./setup-kind-cluster.sh"
    exit 1
fi

# Switch to correct context
echo "🔄 Switching to kind cluster context..."
kubectl config use-context kind-${CLUSTER_NAME}

# Verify cluster is ready
echo "⏳ Verifying cluster is ready..."
kubectl wait --for=condition=Ready nodes --all --timeout=60s

# Check if images exist locally
echo "🐳 Checking Docker images..."
MISSING_IMAGES=()

if ! docker images | grep -q "msreekanth02/personal-trackers-app.*3.0.0"; then
    MISSING_IMAGES+=("msreekanth02/personal-trackers-app:3.0.0")
fi

if ! docker images | grep -q "msreekanth02/personal-trackers-database.*3.0.0"; then
    MISSING_IMAGES+=("msreekanth02/personal-trackers-database:3.0.0")
fi

if [ ${#MISSING_IMAGES[@]} -ne 0 ]; then
    echo "❌ Missing Docker images:"
    for img in "${MISSING_IMAGES[@]}"; do
        echo "   - $img"
    done
    echo ""
    echo "Please build images first: ./build-consolidated-images-fixed.sh"
    exit 1
fi

# Load images into kind cluster
echo "📦 Loading images into kind cluster..."
kind load docker-image msreekanth02/personal-trackers-app:3.0.0 --name ${CLUSTER_NAME}
kind load docker-image msreekanth02/personal-trackers-database:3.0.0 --name ${CLUSTER_NAME}

# Apply Kubernetes manifests in correct order
echo "☸️  Applying Kubernetes manifests..."
echo "📁 Applying namespace..."
kubectl apply -f resources/namespace.yaml

echo "🔐 Applying secrets and config..."
kubectl apply -f resources/secret.yaml
kubectl apply -f resources/configmap-app-config.yaml
kubectl apply -f resources/configmap-nginx.yaml

echo "💾 Applying storage..."
kubectl apply -f resources/persistentvolumeclaim.yaml
kubectl apply -f resources/serviceaccount.yaml

echo "🚀 Applying deployments..."
kubectl apply -f resources/deployment-mysql.yaml
kubectl apply -f resources/deployment-app.yaml

echo "🌐 Applying services and networking..."
kubectl apply -f resources/services.yaml
kubectl apply -f resources/ingress.yaml

echo "📊 Applying scaling and policies..."
kubectl apply -f resources/horizontalpodautoscaler.yaml
kubectl apply -f resources/poddisruptionbudget.yaml

# Wait for namespace to be ready
echo "⏳ Waiting for namespace to be ready..."
kubectl wait --for=condition=Ready --timeout=60s namespace/${NAMESPACE} || true

# Wait for database to be ready
echo "🗄️  Waiting for database to be ready..."
kubectl wait --for=condition=Available deployment/mysql-database -n ${NAMESPACE} --timeout=300s

# Wait for application to be ready  
echo "📱 Waiting for application to be ready..."
kubectl wait --for=condition=Available deployment/personal-trackers-app -n ${NAMESPACE} --timeout=300s

# Wait for ingress controller to be ready
echo "🌐 Waiting for ingress controller..."
kubectl wait --namespace ingress-nginx \
  --for=condition=ready pod \
  --selector=app.kubernetes.io/component=controller \
  --timeout=300s

# Get cluster and host information
echo ""
echo "📊 Deployment Status:"
echo "==================="

kubectl get all -n ${NAMESPACE}

echo ""
echo "🌐 Ingress Information:"
kubectl get ingress -n ${NAMESPACE}

# Get host IP for nip.io
HOST_IP=$(ifconfig | grep "inet " | grep -v "127.0.0.1" | head -1 | awk '{print $2}')

echo ""
echo "📍 Access URLs:"
echo "=============="
echo "🎯 Task Manager:       http://tasks.${HOST_IP}.nip.io"
echo "💰 Financial Tracker:  http://finance.${HOST_IP}.nip.io"
echo "📱 Main Application:    http://app.${HOST_IP}.nip.io"
echo "🔗 NodePort Access:     http://localhost:30080"

# Health checks
echo ""
echo "🏥 Health Checks:"
echo "================"

echo "⏳ Waiting for applications to be fully ready..."
sleep 30

# Test NodePort access
echo "🔍 Testing NodePort access..."
if curl -f -s http://localhost:30080/health > /dev/null; then
    echo "✅ NodePort health check passed"
else
    echo "⚠️  NodePort health check failed (this may be normal during startup)"
fi

# Test database connectivity
echo "🔍 Testing database connectivity..."
DB_POD=$(kubectl get pods -n ${NAMESPACE} -l app=mysql-database -o jsonpath='{.items[0].metadata.name}')
if [ -n "$DB_POD" ]; then
    echo "📊 Database pod: $DB_POD"
    
    # Test task manager database
    TASK_COUNT=$(kubectl exec -n ${NAMESPACE} $DB_POD -- mysql -u tracker_user -psecure_password_123 -e "USE task_manager_db; SELECT COUNT(*) FROM tasks;" 2>/dev/null | tail -n 1)
    echo "📝 Tasks in database: $TASK_COUNT"
    
    # Test financial database
    ACCOUNT_COUNT=$(kubectl exec -n ${NAMESPACE} $DB_POD -- mysql -u tracker_user -psecure_password_123 -e "USE financial_tracker_db; SELECT COUNT(*) FROM accounts;" 2>/dev/null | tail -n 1)
    echo "💳 Accounts in database: $ACCOUNT_COUNT"
else
    echo "⚠️  Could not find database pod"
fi

# Test application pods
echo "🔍 Testing application pods..."
APP_PODS=$(kubectl get pods -n ${NAMESPACE} -l app=personal-trackers-app --no-headers | wc -l)
echo "🚀 Application pods running: $APP_PODS"

# Display pod status
echo ""
echo "📊 Pod Details:"
kubectl get pods -n ${NAMESPACE} -o wide

echo ""
echo "🏷️  Pod Resources:"
kubectl top pods -n ${NAMESPACE} 2>/dev/null || echo "⚠️  Metrics not available yet"

echo ""
echo "📊 Service Endpoints:"
kubectl get endpoints -n ${NAMESPACE}

# Create access script
cat > access-apps.sh << EOF
#!/bin/bash
# Personal Trackers v3.0.0 - Access Script

echo "🌐 Opening Personal Trackers applications..."

# Get host IP
HOST_IP=\$(ifconfig | grep "inet " | grep -v "127.0.0.1" | head -1 | awk '{print \$2}')

echo "📱 Available applications:"
echo "   Task Manager:      http://tasks.\${HOST_IP}.nip.io"
echo "   Financial Tracker: http://finance.\${HOST_IP}.nip.io"  
echo "   Main App:          http://app.\${HOST_IP}.nip.io"
echo "   NodePort:          http://localhost:30080"
echo ""

# Test connectivity
echo "🔍 Testing connectivity..."
for url in "http://localhost:30080" "http://tasks.\${HOST_IP}.nip.io" "http://finance.\${HOST_IP}.nip.io" "http://app.\${HOST_IP}.nip.io"; do
    if curl -f -s "\$url/health" > /dev/null; then
        echo "✅ \$url - OK"
    else
        echo "❌ \$url - Failed"
    fi
done

echo ""
echo "💡 Use 'kubectl port-forward -n personal-trackers service/personal-trackers-app-service 8080:80' for local access"
EOF

chmod +x access-apps.sh

echo ""
echo "✅ SUCCESS! Personal Trackers v3.0.0 deployed!"
echo ""
echo "🎯 Quick Access:"
echo "   NodePort:     http://localhost:30080"
echo "   nip.io URLs:  ./access-apps.sh"
echo ""
echo "🔧 Management Commands:"
echo "   Logs:         kubectl logs -n ${NAMESPACE} -l app=personal-trackers-app -f"
echo "   Shell:        kubectl exec -it -n ${NAMESPACE} deployment/personal-trackers-app -- /bin/bash"
echo "   DB Shell:     kubectl exec -it -n ${NAMESPACE} deployment/mysql-database -- mysql -u tracker_user -p"
echo "   Scale:        kubectl scale -n ${NAMESPACE} deployment/personal-trackers-app --replicas=5"
echo "   Delete:       kubectl delete namespace ${NAMESPACE}"
echo ""
echo "📊 Monitor with:"
echo "   kubectl get pods -n ${NAMESPACE} -w"
echo "   kubectl top pods -n ${NAMESPACE}"
echo ""
echo "🚀 Deployment complete!"
