# Latency Monitoring Infrastructure Lab

A minimal infrastructure-as-code solution that provisions two AWS EC2 instances and deploys a latency monitoring application.

## Architecture

- **Monitor Instance**: Runs a Flask application that measures network latency to the target instance
- **Target Instance**: Simple server that responds to ping requests
- **Network**: Custom VPC with public subnet and security groups

## Quick Start

### Prerequisites

- AWS CLI configured with appropriate credentials
- Terraform >= 1.0
- An existing AWS key pair for SSH access

### Deploy Infrastructure

1. **Configure variables**:
   ```bash
   cd infra/envs/dev
   cp terraform.tfvars.example terraform.tfvars
   # Edit terraform.tfvars with your AWS key pair name
   ```

2. **Check readiness**:
   ```bash
   ./check-ready.sh dev
   ```

3. **Deploy**:
   ```bash
   ./deploy.sh dev apply
   ```

3. **Access metrics**:
   The deployment will output the metrics endpoint URL. Wait 2-3 minutes for the application to be ready.

### Clean Up

```bash
./deploy.sh dev destroy
```

## Module Versioning

### Development vs Production
- **Dev Environment**: Uses local module (`../../../modules/latency-lab`) for rapid development
- **Prod Environment**: Uses Git-tagged versions (`?ref=v1.0.0`) for stability

### Version Management
1. **Make changes** in `modules/latency-lab/`
2. **Test in dev**: `./deploy.sh dev apply`
3. **Tag stable version**: `./tag-version.sh v1.1.0`
4. **Update prod** to use new tag in `infra/envs/prod/main.tf`
5. **Deploy prod**: `./deploy.sh prod apply`

### Environment Isolation
- Dev uses latest code for testing
- Prod uses proven, tagged versions
- No accidental prod changes from dev experiments

## Technology Choices

### Infrastructure
- **Terraform**: Industry-standard IaC tool with excellent AWS provider
- **AWS EC2**: Simple, cost-effective compute instances
- **t3.micro**: Free tier eligible, sufficient for this workload

### Application
- **Python Flask**: Minimal web framework, quick to deploy
- **Ping (ICMP)**: Simple, reliable latency measurement method
- **Systemd**: Built-in service management on Ubuntu

### Automation
- **Cloud-init**: Native AWS instance initialization
- **User data scripts**: Embedded deployment automation

## API Endpoints

### GET /metrics
Returns current latency measurement:
```json
{
  "latency_ms": 1.234,
  "timestamp": "2024-01-15T10:30:45.123456",
  "status": "ok"
}
```

### GET /health
Health check endpoint:
```json
{
  "status": "healthy"
}
```

## Local Development

Test the application locally:

```bash
cd app
pip install -r requirements.txt
TARGET_IP=8.8.8.8 python app.py
```

Access metrics at: http://localhost:5000/metrics

## Project Structure

```
infra-lab/
├── app/                    # Application code
│   ├── monitor.py         # Flask latency monitor
│   ├── app.py            # Local development version
│   └── requirements.txt   # Python dependencies
├── modules/               # Reusable Terraform modules
│   └── latency-lab/      # Latency monitoring module
│       ├── main.tf       # Module resources
│       ├── variables.tf  # Module variables
│       ├── outputs.tf    # Module outputs
│       ├── versions.tf   # Version constraints
│       └── user-data-*.sh # Cloud-init scripts
├── infra/envs/           # Environment configurations
│   ├── dev/              # Development (uses local module)
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   ├── outputs.tf
│   │   └── terraform.tfvars.example
│   └── prod/             # Production (uses tagged versions)
│       ├── main.tf
│       ├── variables.tf
│       ├── outputs.tf
│       └── terraform.tfvars.example
├── check-ready.sh        # Deployment readiness check
├── deploy.sh             # Deployment automation
├── tag-version.sh        # Version tagging script
└── README.md            # This file
```

## Assumptions & Limitations

### Assumptions
- AWS credentials are configured locally
- SSH key pair exists in the target AWS region
- ICMP traffic is allowed (default in most networks)

### Limitations
- **Single AZ deployment**: Both instances in same availability zone
- **No HTTPS**: HTTP-only metrics endpoint for simplicity
- **Basic monitoring**: Only ping-based latency, no advanced metrics
- **No persistence**: Metrics are not stored historically
- **No authentication**: Metrics endpoint is publicly accessible

### Security Considerations
- Security group restricts access to necessary ports only
- Metrics endpoint accessible only from within VPC (port 5000)
- SSH access requires key pair authentication

## Monitoring & Troubleshooting

### Check application status
```bash
# SSH to monitor instance
ssh -i your-key.pem ubuntu@<monitor-public-ip>
sudo systemctl status latency-monitor
sudo journalctl -u latency-monitor -f
```

### Test connectivity
```bash
# From monitor instance
ping <target-private-ip>
curl localhost:5000/metrics
```

## Cost Estimation

- 2x t3.micro instances: ~$16.80/month (free tier: $0)
- Data transfer: Minimal for ping traffic
- Total estimated cost: <$20/month

*Use [AWS Pricing Calculator](https://calculator.aws) for detailed estimates*

## Latency Analysis & Observations

### Expected Latency Sources
- **Network RTT**: Primary latency component (~0.1-2ms within same AZ)
- **ICMP Processing**: Kernel-level ping processing overhead
- **Instance Load**: CPU/memory usage affecting response times
- **Hypervisor Overhead**: AWS virtualization layer latency

### Observed Patterns
**Real Deployment Results (us-east-1d, t3.micro instances):**

**Measured Latency Range:** 0.200ms - 0.281ms
- **Average**: ~0.215ms
- **Minimum**: 0.200ms  
- **Maximum**: 0.281ms
- **Consistency**: Very stable, ±0.04ms variation

**Key Observations:**
- **Same-AZ Performance**: Excellent sub-millisecond latency
- **Network Stability**: No packet loss, consistent response times
- **Instance Placement**: Both instances in us-east-1d (optimal for low latency)
- **Private Network**: 172.31.x.x addressing (AWS default VPC)
- **Measurement Method**: ICMP ping with 1-packet samples every 5 seconds

### Improvement Ideas

**Sources of Observed Latency (0.2-0.28ms):**
1. **Physical Network**: Fiber optic transmission within AWS data center
2. **Switch Latency**: Network equipment processing (~0.1ms)
3. **Hypervisor Overhead**: AWS Nitro system virtualization layer
4. **OS Kernel**: Ubuntu ICMP stack processing time
5. **Instance CPU**: t3.micro baseline performance impact

**For Better Precision:**
- **hping3**: Microsecond-level timing (current: millisecond)
- **TCP Connect**: Application-layer latency measurement
- **Jitter Analysis**: Standard deviation tracking
- **Enhanced Networking**: SR-IOV for t3.medium+ instances

**Production Best Practices:**

**EC2 Instances:**
- **Multi-AZ Deployment**: Deploy monitor and target in different AZs
- **Instance Profiles**: Use IAM roles instead of hardcoded credentials
- **EBS Encryption**: Enable encryption at rest for instance storage
- **Instance Monitoring**: Enable detailed CloudWatch monitoring
- **Reserved Instances**: Use for predictable workloads to reduce costs

**VPC & Networking:**
- **Private Subnets**: Move instances to private subnets with NAT Gateway
- **Security Groups**: Restrict port 5000 to specific CIDR ranges
- **VPC Flow Logs**: Enable for network traffic analysis
- **Multiple AZs**: Use separate subnets in different availability zones

**Application & Monitoring:**
- **CloudWatch Metrics**: Send custom latency metrics to CloudWatch
- **CloudWatch Alarms**: Alert on high latency or instance failures
- **CloudWatch Logs**: Centralize application logs from systemd
- **Health Checks**: Add /health endpoint monitoring
- **HTTPS**: Use ALB with SSL termination for secure access

**Operational Excellence:**
- **Terraform State**: Use remote state with S3 backend and DynamoDB locking
- **Module Versioning**: Pin production to stable module versions
- **Automated Deployment**: Use CI/CD for infrastructure changes
- **Backup Strategy**: Regular EBS snapshots for data protection
- **Tagging Strategy**: Consistent resource tagging for cost allocation