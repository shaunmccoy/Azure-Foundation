output "log_analytics_workspace_id" {
  description = "Workspace resource ID, the value other modules take as log_analytics_workspace_id."
  value       = module.log_analytics.id
}

output "solution_ids" {
  description = "Map of solution name to solution resource ID."
  value       = module.log_analytics.solution_ids
}
