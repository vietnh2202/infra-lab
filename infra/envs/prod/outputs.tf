output "monitor_public_ip" {
  description = "Public IP of the monitor instance"
  value       = module.latency_lab.monitor_public_ip
}

output "target_public_ip" {
  description = "Public IP of the target instance"
  value       = module.latency_lab.target_public_ip
}

output "latency_endpoint" {
  description = "URL to access latency metrics"
  value       = module.latency_lab.latency_endpoint
}