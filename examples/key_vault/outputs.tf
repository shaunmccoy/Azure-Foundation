output "key_vault_id" {
  description = "Key Vault resource ID."
  value       = module.key_vault.id
}

output "vault_uri" {
  description = "Vault URI, resolvable to the private endpoint from inside the virtual network."
  value       = module.key_vault.vault_uri
}

output "private_ip_address" {
  description = "Private IP of the vault's private endpoint."
  value       = module.key_vault.private_ip_address
}
