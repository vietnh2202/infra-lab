output "monitor_public_ip" {
  description = "Public IP of the monitor instance"
  value       = aws_instance.monitor.public_ip
}

output "target_public_ip" {
  description = "Public IP of the target instance"
  value       = aws_instance.target.public_ip
}

output "monitor_private_ip" {
  description = "Private IP of the monitor instance"
  value       = aws_instance.monitor.private_ip
}

output "target_private_ip" {
  description = "Private IP of the target instance"
  value       = aws_instance.target.private_ip
}

output "latency_endpoint" {
  description = "URL to access latency metrics"
  value       = "http://${aws_instance.monitor.public_ip}:5000/metrics"
}

output "vpc_id" {
  description = "VPC ID used for deployment"
  value       = data.aws_vpc.default.id
}