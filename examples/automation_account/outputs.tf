output "automation_account_id" {
  description = "Automation account resource ID."
  value       = module.automation_account.id
}

output "runbook_ids" {
  description = "Map of runbook name to resource ID."
  value       = module.automation_account.runbook_ids
}

output "principal_id" {
  description = "Object ID of the account's managed identity, for further role assignments."
  value       = module.automation_account.principal_id
}
