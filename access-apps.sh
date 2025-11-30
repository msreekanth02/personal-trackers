#!/bin/bash
# Personal Trackers v3.0.0 - Access Script

echo "🌐 Personal Trackers v3.0.0 - Application Access"
echo "=============================================="

# Get host IP
HOST_IP=$(ifconfig | grep "inet " | grep -v "127.0.0.1" | head -1 | awk '{print $2}')

echo "📱 Available applications:"
echo "   ✅ WORKING NODEPORT ACCESS:"
echo "      Main App:          http://localhost:30080"
echo "      Task Manager:      http://localhost:30080/"
echo "      Financial Tracker: http://localhost:30080/finance"
echo "      Health Check:      http://localhost:30080/health"
echo ""
echo "   🌐 NIP.IO DOMAIN ACCESS (WORKING!):"
echo "      Main App:          http://app.${HOST_IP}.nip.io:30080"
echo "      Task Manager:      http://tasks.${HOST_IP}.nip.io:30080"  
echo "      Financial Tracker: http://finance.${HOST_IP}.nip.io:30080"
echo ""

# Test connectivity
echo "🔍 Testing connectivity..."
echo "Testing NodePort access..."
if curl -f -s "http://localhost:30080/health" > /dev/null; then
    echo "✅ NodePort (http://localhost:30080) - WORKING"
else
    echo "❌ NodePort (http://localhost:30080) - Failed"
fi

echo "Testing nip.io access (direct via NodePort)..."
if curl -f -s "http://app.${HOST_IP}.nip.io:30080/health" > /dev/null 2>&1; then
    echo "✅ nip.io (http://app.${HOST_IP}.nip.io:30080) - WORKING"
else
    echo "❌ nip.io access failed - check network connectivity"
fi

echo ""
echo "🚀 Quick Start:"
echo "   1. Direct Access:    open http://localhost:30080"
echo "   2. nip.io Domains:   open http://app.${HOST_IP}.nip.io:30080"
echo "   3. Tasks:            open http://tasks.${HOST_IP}.nip.io:30080"
echo "   4. Finance:          open http://finance.${HOST_IP}.nip.io:30080"
