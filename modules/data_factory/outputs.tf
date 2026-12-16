output "id" {
  description = "Data factory resource ID."
  value       = azurerm_data_factory.this.id
}

output "name" {
  description = "Data factory name."
  value       = azurerm_data_factory.this.name
}

output "principal_id" {
  description = "Principal ID of the factory's system-assigned identity. Grant it roles on the data stores it reads and writes."
  value       = azurerm_data_factory.this.identity[0].principal_id
}

output "managed_integration_runtime_name" {
  description = "Name of the integration runtime in the managed virtual network, or null when the managed network is off."
  value       = one(azurerm_data_factory_integration_runtime_azure.managed[*].name)
}

output "managed_private_endpoint_ids" {
  description = "Map of managed private endpoint name to resource ID."
  value       = { for k, e in azurerm_data_factory_managed_private_endpoint.this : k => e.id }
}

output "private_ip_addresses" {
  description = "Map of sub-resource to private endpoint IP."
  value       = { for k, pe in azurerm_private_endpoint.this : k => pe.private_service_connection[0].private_ip_address }
}
