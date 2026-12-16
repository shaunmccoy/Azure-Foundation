output "id" {
  description = "Product resource ID."
  value       = azurerm_api_management_product.this.id
}

output "subscription_ids" {
  description = "Map of consumer key to subscription resource ID. Keys themselves are never output."
  value       = { for key, subscription in azurerm_api_management_subscription.this : key => subscription.id }
}

output "subscription_key_secret_names" {
  description = "Map of consumer key to the Key Vault secret holding its subscription key, when key_vault_id is set."
  value       = { for key, secret in azurerm_key_vault_secret.subscription_key : key => secret.name }
}
