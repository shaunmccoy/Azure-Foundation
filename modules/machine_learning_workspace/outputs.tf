output "id" {
  description = "Machine Learning workspace resource ID."
  value       = azurerm_machine_learning_workspace.this.id
}

output "name" {
  description = "Machine Learning workspace name."
  value       = azurerm_machine_learning_workspace.this.name
}

output "workspace_id" {
  description = "Immutable workspace GUID."
  value       = azurerm_machine_learning_workspace.this.workspace_id
}

output "discovery_url" {
  description = "URL clients use to discover the workspace's service endpoints."
  value       = azurerm_machine_learning_workspace.this.discovery_url
}

output "principal_id" {
  description = "Principal ID of the workspace's system-assigned identity."
  value       = azurerm_machine_learning_workspace.this.identity[0].principal_id
}

output "application_insights_id" {
  description = "ID of the workspace's Application Insights component."
  value       = azurerm_application_insights.this.id
}

output "private_ip_address" {
  description = "Private IP of the workspace's private endpoint, or null when none is created."
  value       = one(azurerm_private_endpoint.this[*].private_service_connection[0].private_ip_address)
}
