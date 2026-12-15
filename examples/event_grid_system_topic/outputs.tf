output "system_topic_id" {
  description = "System topic resource ID."
  value       = module.storage_events.id
}

output "system_topic_name" {
  description = "System topic name, for event subscriptions."
  value       = module.storage_events.name
}

output "principal_id" {
  description = "Object ID of the topic's managed identity. Grant it a sender role on each delivery destination."
  value       = module.storage_events.principal_id
}
