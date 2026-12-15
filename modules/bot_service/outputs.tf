output "id" {
  description = "Bot resource ID."
  value       = azurerm_bot_service_azure_bot.this.id
}

output "name" {
  description = "Bot resource name (the bot handle)."
  value       = azurerm_bot_service_azure_bot.this.name
}

output "private_ip_addresses" {
  description = "Map of sub-resource to private endpoint IP."
  value       = { for k, pe in azurerm_private_endpoint.this : k => pe.private_service_connection[0].private_ip_address }
}
