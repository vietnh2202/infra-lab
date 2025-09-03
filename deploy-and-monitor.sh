#!/bin/bash
set -e

echo "🚀 Starting full deployment and monitoring process..."

# Step 1: Check readiness
echo "📋 Step 1: Checking deployment readiness..."
bash check-ready.sh dev

# Step 2: Dry run
echo "📋 Step 2: Running dry run (terraform plan)..."
bash deploy.sh dev plan

# Step 3: Deploy
echo "🏗️ Step 3: Deploying infrastructure..."
bash deploy.sh dev apply

# Step 4: Wait for instances to be ready
echo "⏳ Step 4: Waiting for instances to initialize (3 minutes)..."
sleep 180

# Step 5: Get deployment outputs
echo "📊 Step 5: Getting deployment information..."
cd infra/envs/dev
MONITOR_IP=$(terraform output -raw monitor_public_ip)
TARGET_IP=$(terraform output -raw target_public_ip)
LATENCY_ENDPOINT=$(terraform output -raw latency_endpoint)

echo "Monitor IP: $MONITOR_IP"
echo "Target IP: $TARGET_IP"
echo "Latency Endpoint: $LATENCY_ENDPOINT"

# Step 6: Monitor latency for analysis
echo "📈 Step 6: Collecting latency measurements for analysis..."
echo "Collecting 20 samples over 2 minutes..."

for i in {1..20}; do
    echo "Sample $i/20:"
    curl -s "$LATENCY_ENDPOINT" | jq '.' || echo "Service not ready yet"
    sleep 6
done

echo "✅ Deployment and initial monitoring complete!"
echo "Access your metrics at: $LATENCY_ENDPOINT"