data "aws_availability_zones" "available" {
  state = "available"
}

# Use default VPC for cost optimization in dev
data "aws_vpc" "default" {
  default = true
}

data "aws_subnets" "default" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default.id]
  }
}

# Security group
resource "aws_security_group" "latency_lab" {
  name_prefix = "${var.project_name}-"
  vpc_id      = data.aws_vpc.default.id
  
  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
  
  ingress {
    from_port   = 5000
    to_port     = 5000
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]  # Allow from anywhere for dev testing
  }
  
  ingress {
    from_port = -1
    to_port   = -1
    protocol  = "icmp"
    self      = true
  }
  
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
  
  tags = {
    Name        = "${var.project_name}-sg"
    Environment = var.environment
  }
}

# Get latest Ubuntu AMI
data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"]
  
  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"]
  }
}

# EC2 instances
resource "aws_instance" "monitor" {
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = var.instance_type
  key_name              = var.key_name
  vpc_security_group_ids = [aws_security_group.latency_lab.id]
  subnet_id             = tolist(data.aws_subnets.default.ids)[0]
  user_data             = base64encode(templatefile("${path.module}/user-data-monitor.sh", {
    target_ip = aws_instance.target.private_ip
  }))
  
  tags = {
    Name        = "${var.project_name}-monitor"
    Role        = "monitor"
    Environment = var.environment
  }
}

resource "aws_instance" "target" {
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = var.instance_type
  key_name              = var.key_name
  vpc_security_group_ids = [aws_security_group.latency_lab.id]
  subnet_id             = tolist(data.aws_subnets.default.ids)[0]
  user_data             = base64encode(file("${path.module}/user-data-target.sh"))
  
  tags = {
    Name        = "${var.project_name}-target"
    Role        = "target"
    Environment = var.environment
  }
}