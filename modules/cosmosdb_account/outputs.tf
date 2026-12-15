output "id" {
  description = "Cosmos DB account resource ID."
  value       = azurerm_cosmosdb_account.this.id
}

output "name" {
  description = "Cosmos DB account name."
  value       = azurerm_cosmosdb_account.this.name
}

output "endpoint" {
  description = "Account endpoint URL. Connect with an Entra ID credential, not a key."
  value       = azurerm_cosmosdb_account.this.endpoint
}

output "read_endpoints" {
  description = "Regional read endpoints."
  value       = azurerm_cosmosdb_account.this.read_endpoints
}

output "write_endpoints" {
  description = "Regional write endpoints."
  value       = azurerm_cosmosdb_account.this.write_endpoints
}

output "principal_id" {
  description = "Principal ID of the account's system-assigned identity."
  value       = azurerm_cosmosdb_account.this.identity[0].principal_id
}

output "sql_database_ids" {
  description = "Map of database name to resource ID."
  value       = { for k, db in azurerm_cosmosdb_sql_database.this : k => db.id }
}

output "sql_container_ids" {
  description = "Map of \"database/container\" to resource ID."
  value       = { for k, c in azurerm_cosmosdb_sql_container.this : k => c.id }
}

output "private_endpoint_id" {
  description = "Private endpoint resource ID, or null when none is created."
  value       = one(azurerm_private_endpoint.this[*].id)
}
