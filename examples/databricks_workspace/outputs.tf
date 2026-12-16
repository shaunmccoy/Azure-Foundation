output "workspace_id" {
  description = "Databricks workspace resource ID."
  value       = module.databricks.id
}

output "workspace_url" {
  description = "Workspace host name, resolvable to the private endpoint from inside the virtual network."
  value       = module.databricks.workspace_url
}

output "private_ip_addresses" {
  description = "Map of private endpoint label to private IP."
  value       = module.databricks.private_ip_addresses
}
