output "id" {
  description = "SQL server resource ID."
  value       = azurerm_mssql_server.this.id
}

output "name" {
  description = "SQL server name."
  value       = azurerm_mssql_server.this.name
}

output "fully_qualified_domain_name" {
  description = "Server host name for connection strings."
  value       = azurerm_mssql_server.this.fully_qualified_domain_name
}

output "principal_id" {
  description = "Principal ID of the server's system-assigned identity."
  value       = azurerm_mssql_server.this.identity[0].principal_id
}

output "database_ids" {
  description = "Map of database name to resource ID."
  value       = { for k, db in azurerm_mssql_database.this : k => db.id }
}

output "sql_administrator_password_secret_id" {
  description = "Versionless Key Vault ID of the generated SQL administrator password, or null on Entra ID-only servers."
  value       = one(azurerm_key_vault_secret.sql_administrator[*].versionless_id)
}

output "private_ip_address" {
  description = "Private IP of the server's private endpoint, or null when none is created."
  value       = one(azurerm_private_endpoint.this[*].private_service_connection[0].private_ip_address)
}
