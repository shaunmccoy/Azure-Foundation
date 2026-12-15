output "secret_ids" {
  description = "Map of secret name to its versioned ID."
  value       = { for name, secret in azurerm_key_vault_secret.this : name => secret.id }
}

output "versionless_ids" {
  description = "Map of secret name to its versionless ID, for consumers that should follow rotations."
  value       = { for name, secret in azurerm_key_vault_secret.this : name => secret.versionless_id }
}
