terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

module "latency_lab" {
  source = "../../../modules/latency-lab"
  
  aws_region    = var.aws_region
  environment   = var.environment
  instance_type = var.instance_type
  key_name      = var.key_name
}