output "workspace_id" {
  description = "Machine Learning workspace resource ID."
  value       = module.machine_learning.id
}

output "principal_id" {
  description = "Object ID of the workspace's managed identity."
  value       = module.machine_learning.principal_id
}

output "private_ip_address" {
  description = "Private IP of the workspace's private endpoint."
  value       = module.machine_learning.private_ip_address
}
