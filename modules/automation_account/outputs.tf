output "id" {
  description = "Automation account resource ID."
  value       = azurerm_automation_account.this.id
}

output "name" {
  description = "Automation account name."
  value       = azurerm_automation_account.this.name
}

output "principal_id" {
  description = "Object ID of the account's system-assigned identity. Grant it the roles the runbooks need."
  value       = azurerm_automation_account.this.identity[0].principal_id
}

output "hybrid_service_url" {
  description = "URL the Hybrid Worker VM extension registers against (its AutomationAccountURL setting)."
  value       = azurerm_automation_account.this.hybrid_service_url
}

output "hybrid_worker_group_ids" {
  description = "Map of hybrid worker group name to resource ID."
  value       = { for name, group in azurerm_automation_hybrid_runbook_worker_group.this : name => group.id }
}

output "runbook_ids" {
  description = "Map of runbook name to resource ID."
  value       = { for name, runbook in azurerm_automation_runbook.this : name => runbook.id }
}

output "private_ip_addresses" {
  description = "Map of sub-resource to private endpoint IP."
  value       = { for k, pe in azurerm_private_endpoint.this : k => pe.private_service_connection[0].private_ip_address }
}
