output "id" {
  description = "Databricks workspace resource ID."
  value       = azurerm_databricks_workspace.this.id
}

output "name" {
  description = "Databricks workspace name."
  value       = azurerm_databricks_workspace.this.name
}

output "workspace_url" {
  description = "Workspace host name (adb-<id>.<n>.azuredatabricks.net)."
  value       = azurerm_databricks_workspace.this.workspace_url
}

output "workspace_id" {
  description = "Numeric workspace ID in the Databricks control plane."
  value       = azurerm_databricks_workspace.this.workspace_id
}

output "managed_resource_group_id" {
  description = "ID of the resource group Databricks manages for the workspace."
  value       = azurerm_databricks_workspace.this.managed_resource_group_id
}

output "access_connector" {
  description = "Access connector created for the storage firewall ({ id, principal_id }), or null."
  value = one([for c in azurerm_databricks_access_connector.this : {
    id           = c.id
    principal_id = c.identity[0].principal_id
  }])
}

output "private_ip_addresses" {
  description = "Map of private endpoint label to private IP."
  value       = { for k, pe in azurerm_private_endpoint.this : k => pe.private_service_connection[0].private_ip_address }
}
