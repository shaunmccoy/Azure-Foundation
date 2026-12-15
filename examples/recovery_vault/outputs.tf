output "recovery_vault_id" {
  description = "Recovery Services vault resource ID."
  value       = module.recovery_vault.id
}

output "recovery_vault_name" {
  description = "Recovery Services vault name."
  value       = module.recovery_vault.name
}
