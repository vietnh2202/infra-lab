#!/bin/bash
set -e

ENV=${1:-dev}
ACTION=${2:-apply}

echo "🚀 Deploying latency lab infrastructure..."
echo "Environment: $ENV"
echo "Action: $ACTION"

cd "infra/envs/$ENV"

# Check if terraform.tfvars exists
if [ ! -f "terraform.tfvars" ]; then
    echo "❌ terraform.tfvars not found!"
    echo "Please copy terraform.tfvars.example to terraform.tfvars and update with your values"
    exit 1
fi

# Initialize Terraform
echo "📦 Initializing Terraform..."
terraform init

# Plan or Apply
if [ "$ACTION" = "plan" ]; then
    echo "📋 Planning infrastructure changes..."
    terraform plan -detailed-exitcode
elif [ "$ACTION" = "apply" ]; then
    echo "🏗️  Applying infrastructure changes..."
    terraform apply -auto-approve
    
    echo ""
    echo "✅ Deployment complete!"
    echo ""
    echo "📊 Access your latency metrics at:"
    terraform output -raw latency_endpoint
    echo ""
    echo "⏱️  Note: It may take 2-3 minutes for the application to be fully ready"
elif [ "$ACTION" = "destroy" ]; then
    echo "💥 Destroying infrastructure..."
    terraform destroy -auto-approve
else
    echo "❌ Invalid action. Use: plan, apply, or destroy"
    exit 1
fi