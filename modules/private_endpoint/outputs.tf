output "id" {
  description = "Private endpoint resource ID."
  value       = azurerm_private_endpoint.this.id
}

output "name" {
  description = "Private endpoint name."
  value       = azurerm_private_endpoint.this.name
}

output "private_ip_address" {
  description = "Private IP of the endpoint."
  value       = azurerm_private_endpoint.this.private_service_connection[0].private_ip_address
}

output "network_interface_id" {
  description = "ID of the endpoint's network interface."
  value       = azurerm_private_endpoint.this.network_interface[0].id
}

output "custom_dns_configs" {
  description = "FQDNs and IPs to register yourself when private_dns_zone_ids is empty."
  value       = azurerm_private_endpoint.this.custom_dns_configs
}
