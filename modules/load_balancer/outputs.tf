output "id" {
  description = "Load balancer resource ID."
  value       = azurerm_lb.this.id
}

output "name" {
  description = "Load balancer name."
  value       = azurerm_lb.this.name
}

output "frontend_private_ip_addresses" {
  description = "Map of frontend IP configuration name to private IP address."
  value       = { for frontend in azurerm_lb.this.frontend_ip_configuration : frontend.name => frontend.private_ip_address }
}

output "frontend_ip_configuration_ids" {
  description = "Map of frontend IP configuration name to ID, e.g. for a Private Link service."
  value       = { for frontend in azurerm_lb.this.frontend_ip_configuration : frontend.name => frontend.id }
}

output "backend_address_pool_ids" {
  description = "Map of backend address pool name to ID."
  value       = { for name, pool in azurerm_lb_backend_address_pool.this : name => pool.id }
}

output "probe_ids" {
  description = "Map of probe name to ID."
  value       = { for name, probe in azurerm_lb_probe.this : name => probe.id }
}

output "rule_ids" {
  description = "Map of load-balancing rule name to ID."
  value       = { for name, rule in azurerm_lb_rule.this : name => rule.id }
}

output "nat_rule_ids" {
  description = "Map of inbound NAT rule name to ID."
  value       = { for name, rule in azurerm_lb_nat_rule.this : name => rule.id }
}
