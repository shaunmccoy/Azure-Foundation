output "id" {
  description = "Cognitive Services account resource ID."
  value       = azurerm_cognitive_account.this.id
}

output "name" {
  description = "Cognitive Services account name."
  value       = azurerm_cognitive_account.this.name
}

output "endpoint" {
  description = "Endpoint URL of the account. Clients authenticate with Entra ID tokens."
  value       = azurerm_cognitive_account.this.endpoint
}

output "principal_id" {
  description = "Object ID of the account's system-assigned identity."
  value       = azurerm_cognitive_account.this.identity[0].principal_id
}

output "private_ip_address" {
  description = "Private IP of the account's private endpoint, or null without one."
  value       = one(azurerm_private_endpoint.this[*].private_service_connection[0].private_ip_address)
}
