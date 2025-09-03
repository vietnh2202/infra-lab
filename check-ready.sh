#!/bin/bash
set -e

ENV=${1:-dev}

echo "🔍 Checking deployment readiness for environment: $ENV"

# Check if environment directory exists
if [ ! -d "infra/envs/$ENV" ]; then
    echo "❌ Environment directory infra/envs/$ENV does not exist"
    exit 1
fi

cd "infra/envs/$ENV"

# Check if terraform.tfvars exists
if [ ! -f "terraform.tfvars" ]; then
    echo "❌ terraform.tfvars not found!"
    echo "Please copy terraform.tfvars.example to terraform.tfvars and update with your values"
    exit 1
fi

# Check AWS credentials
echo "🔑 Checking AWS credentials..."
if ! aws sts get-caller-identity > /dev/null 2>&1; then
    echo "❌ AWS credentials not configured or invalid"
    echo "Please run: aws configure"
    exit 1
fi

# Check Terraform installation
echo "🔧 Checking Terraform installation..."
if ! command -v terraform &> /dev/null; then
    echo "❌ Terraform not installed"
    echo "Please install Terraform: https://terraform.io/downloads"
    exit 1
fi

# Validate Terraform configuration
echo "📋 Validating Terraform configuration..."
terraform init -backend=false > /dev/null 2>&1
if ! terraform validate; then
    echo "❌ Terraform configuration is invalid"
    exit 1
fi

# Check key pair exists
KEY_NAME=$(grep 'key_name' terraform.tfvars | cut -d'"' -f2)
AWS_REGION=$(grep 'aws_region' terraform.tfvars | cut -d'"' -f2 || echo "us-east-1")

echo "🔐 Checking if key pair '$KEY_NAME' exists in region '$AWS_REGION'..."
if ! aws ec2 describe-key-pairs --key-names "$KEY_NAME" --region "$AWS_REGION" > /dev/null 2>&1; then
    echo "❌ Key pair '$KEY_NAME' not found in region '$AWS_REGION'"
    echo "Please create the key pair or update terraform.tfvars"
    exit 1
fi

# Check default VPC exists
echo "🏠 Checking if default VPC exists in region '$AWS_REGION'..."
if ! aws ec2 describe-vpcs --filters "Name=is-default,Values=true" --region "$AWS_REGION" --query 'Vpcs[0].VpcId' --output text | grep -v None > /dev/null 2>&1; then
    echo "❌ No default VPC found in region '$AWS_REGION'"
    echo "Please create a default VPC or use a different region"
    exit 1
fi

echo "✅ All checks passed! Ready for deployment."
echo ""
echo "To deploy, run:"
echo "  ./deploy.sh $ENV apply"