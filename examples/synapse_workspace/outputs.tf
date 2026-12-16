output "synapse_workspace_id" {
  description = "Synapse workspace resource ID."
  value       = module.synapse.id
}

output "connectivity_endpoints" {
  description = "Map of endpoint name (dev, sql, sqlOnDemand, web) to URL or host name."
  value       = module.synapse.connectivity_endpoints
}

output "private_ip_addresses" {
  description = "Map of sub-resource (Sql, SqlOnDemand, Dev) to private endpoint IP."
  value       = module.synapse.private_ip_addresses
}

output "data_lake_dfs_endpoint" {
  description = "Data Lake (dfs) endpoint of the workspace's storage account."
  value       = module.data_lake.primary_dfs_endpoint
}
