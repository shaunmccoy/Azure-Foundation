output "storage_account_id" {
  description = "Data Lake storage account resource ID."
  value       = module.data_lake.id
}

output "dfs_endpoint" {
  description = "Data Lake (dfs) endpoint URL, resolvable to the private endpoint from inside the virtual network."
  value       = module.data_lake.primary_dfs_endpoint
}

output "file_system_ids" {
  description = "Map of file system name to resource ID."
  value       = module.data_lake.container_ids
}
