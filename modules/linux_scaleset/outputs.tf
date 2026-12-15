output "id" {
  description = "Scale set resource ID."
  value       = azurerm_linux_virtual_machine_scale_set.this.id
}

output "name" {
  description = "Scale set name."
  value       = azurerm_linux_virtual_machine_scale_set.this.name
}

output "principal_id" {
  description = "Principal ID of the system-assigned identity, or null when there is none."
  value       = try(azurerm_linux_virtual_machine_scale_set.this.identity[0].principal_id, null)
}
