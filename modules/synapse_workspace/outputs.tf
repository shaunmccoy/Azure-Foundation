output "id" {
  description = "Synapse workspace resource ID."
  value       = azurerm_synapse_workspace.this.id
}

output "name" {
  description = "Synapse workspace name."
  value       = azurerm_synapse_workspace.this.name
}

output "connectivity_endpoints" {
  description = "Map of endpoint name (dev, sql, sqlOnDemand, web) to URL or host name."
  value       = azurerm_synapse_workspace.this.connectivity_endpoints
}

output "principal_id" {
  description = "Principal ID of the workspace's system-assigned identity."
  value       = azurerm_synapse_workspace.this.identity[0].principal_id
}

output "managed_resource_group_name" {
  description = "Resource group Synapse manages for the workspace."
  value       = azurerm_synapse_workspace.this.managed_resource_group_name
}

output "filesystem_id" {
  description = "ID of the workspace's default Data Lake Gen2 filesystem."
  value       = azurerm_storage_data_lake_gen2_filesystem.this.id
}

output "sql_pool_ids" {
  description = "Map of dedicated SQL pool name to resource ID."
  value       = { for k, p in azurerm_synapse_sql_pool.this : k => p.id }
}

output "sql_administrator_password_secret_id" {
  description = "Versionless Key Vault ID of the generated SQL administrator password, or null on Entra ID-only workspaces."
  value       = one(azurerm_key_vault_secret.sql_administrator[*].versionless_id)
}

output "private_ip_addresses" {
  description = "Map of sub-resource to private endpoint IP."
  value       = { for k, pe in azurerm_private_endpoint.this : k => pe.private_service_connection[0].private_ip_address }
}
