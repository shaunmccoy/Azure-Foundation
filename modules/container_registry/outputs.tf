output "id" {
  description = "Container registry resource ID."
  value       = azurerm_container_registry.this.id
}

output "name" {
  description = "Container registry name."
  value       = azurerm_container_registry.this.name
}

output "login_server" {
  description = "Registry host name, e.g. example.azurecr.io."
  value       = azurerm_container_registry.this.login_server
}

output "private_ip_address" {
  description = "Private IP of the registry's private endpoint, or null when there is none."
  value       = one(azurerm_private_endpoint.this[*].private_service_connection[0].private_ip_address)
}
