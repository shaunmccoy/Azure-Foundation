output "vm_ids" {
  description = "Map of agent VM name to resource ID."
  value       = { for vm in azurerm_windows_virtual_machine.agents : vm.name => vm.id }
}

output "private_ip_addresses" {
  description = "Map of agent VM name to private IP address."
  value       = { for vm in azurerm_windows_virtual_machine.agents : vm.name => vm.private_ip_address }
}

output "principal_ids" {
  description = "Map of agent VM name to the principal ID of its system-assigned identity. Empty unless system_assigned_identity_enabled is true."
  value       = { for vm in azurerm_windows_virtual_machine.agents : vm.name => vm.identity[0].principal_id if var.system_assigned_identity_enabled }
}

output "admin_password_secret_names" {
  description = "Map of agent VM name to the Key Vault secret holding its administrator password. The passwords are never output."
  value       = { for key, name in local.vm_names : name => azurerm_key_vault_secret.admin_password[key].name }
}

output "network_security_group_id" {
  description = "Network security group attached to the agent NICs."
  value       = module.network_security_group.id
}
