output "frontend_private_ip_addresses" {
  description = "Map of frontend name (web, admin) to private IP address."
  value       = module.load_balancer.frontend_private_ip_addresses
}

output "backend_vm_private_ip_address" {
  description = "Private IP address of the backend VM."
  value       = module.backend_vm.private_ip_address
}

output "load_balancer_id" {
  description = "Load balancer resource ID."
  value       = module.load_balancer.id
}
