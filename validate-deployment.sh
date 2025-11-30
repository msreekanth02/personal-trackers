#!/bin/bash
# Personal Trackers v3.0.0 - Validation Script
# Comprehensive deployment verification

set -e

echo "🔍 Personal Trackers v3.0.0 - Deployment Validation"
echo "=================================================="
echo

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function to check if command exists
check_command() {
    if command -v $1 &> /dev/null; then
        echo -e "✅ $1 is installed"
    else
        echo -e "❌ $1 is not installed"
        return 1
    fi
}

# Function to test URL
test_url() {
    local url=$1
    local name=$2
    if curl -f -s "$url" > /dev/null; then
        echo -e "✅ $name: $url"
    else
        echo -e "❌ $name: $url"
        return 1
    fi
}

echo "🔧 Prerequisites Check:"
echo "======================"
check_command "docker" || exit 1
check_command "kubectl" || exit 1
check_command "kind" || exit 1
echo

echo "☸️ Kubernetes Cluster Check:"
echo "============================="
if kubectl cluster-info &> /dev/null; then
    echo -e "✅ Kubernetes cluster is accessible"
    echo -e "📊 Cluster info:"
    kubectl cluster-info | head -2
else
    echo -e "❌ Kubernetes cluster not accessible"
    echo -e "💡 Run: ./setup-kind-cluster.sh"
    exit 1
fi
echo

echo "🚀 Application Deployment Check:"
echo "================================="
if kubectl get namespace personal-trackers &> /dev/null; then
    echo -e "✅ Namespace 'personal-trackers' exists"
else
    echo -e "❌ Namespace 'personal-trackers' not found"
    echo -e "💡 Run: ./deploy-to-k8s.sh"
    exit 1
fi

# Check pods
echo -e "📊 Pod Status:"
PODS_READY=$(kubectl get pods -n personal-trackers --no-headers | grep -c "1/1.*Running" || echo "0")
TOTAL_PODS=$(kubectl get pods -n personal-trackers --no-headers | wc -l || echo "0")

if [ "$PODS_READY" -eq "$TOTAL_PODS" ] && [ "$TOTAL_PODS" -gt "0" ]; then
    echo -e "✅ All pods are running ($PODS_READY/$TOTAL_PODS)"
else
    echo -e "⚠️  Some pods may not be ready ($PODS_READY/$TOTAL_PODS)"
fi

kubectl get pods -n personal-trackers
echo

echo "🌐 Connectivity Tests:"
echo "======================"

# Test health endpoint
test_url "http://localhost:30080/health" "Health Check"

# Test main application
test_url "http://localhost:30080" "Main Application"

# Get host IP for nip.io testing
HOST_IP=$(ifconfig | grep "inet " | grep -v "127.0.0.1" | head -1 | awk '{print $2}' 2>/dev/null || echo "localhost")

if [ "$HOST_IP" != "localhost" ]; then
    echo -e "📡 Testing nip.io domains (HOST_IP: $HOST_IP):"
    test_url "http://app.$HOST_IP.nip.io:30080" "Main App (nip.io)" || echo -e "⚠️  nip.io might need external network access"
    test_url "http://tasks.$HOST_IP.nip.io:30080" "Tasks Manager (nip.io)" || echo -e "⚠️  nip.io might need external network access"
    test_url "http://finance.$HOST_IP.nip.io:30080" "Financial Tracker (nip.io)" || echo -e "⚠️  nip.io might need external network access"
else
    echo -e "⚠️  Could not determine host IP for nip.io testing"
fi
echo

echo "📊 Resource Summary:"
echo "==================="
echo -e "🗄️  Database:"
kubectl get pods -n personal-trackers -l app=mysql-database --no-headers | awk '{print "   " $1 ": " $3}'

echo -e "📱 Application:"
kubectl get pods -n personal-trackers -l app=personal-trackers-app --no-headers | awk '{print "   " $1 ": " $3}'

echo -e "🌐 Services:"
kubectl get svc -n personal-trackers --no-headers | awk '{print "   " $1 " (" $2 "): " $5}'

echo
echo "🎯 Quick Access URLs:"
echo "===================="
echo -e "• Health Check:    ${BLUE}http://localhost:30080/health${NC}"
echo -e "• Task Manager:    ${BLUE}http://localhost:30080/${NC}"
echo -e "• Finance Tracker: ${BLUE}http://localhost:30080/finance${NC}"
if [ "$HOST_IP" != "localhost" ]; then
    echo -e "• Tasks (nip.io):  ${BLUE}http://tasks.$HOST_IP.nip.io:30080${NC}"
    echo -e "• Finance (nip.io): ${BLUE}http://finance.$HOST_IP.nip.io:30080${NC}"
fi

echo
echo "✅ Validation Complete!"
echo -e "${GREEN}Personal Trackers v3.0.0 is ready for use!${NC}"
echo
echo "💡 Need help? Check README.md for full documentation"
