output "data_factory_id" {
  description = "Data factory resource ID."
  value       = module.data_factory.id
}

output "principal_id" {
  description = "Object ID of the factory's managed identity. Grant it roles on the data stores it reads and writes."
  value       = module.data_factory.principal_id
}

output "private_ip_addresses" {
  description = "Map of sub-resource (dataFactory, portal) to private endpoint IP."
  value       = module.data_factory.private_ip_addresses
}
