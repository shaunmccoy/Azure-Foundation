output "id" {
  description = "System topic resource ID."
  value       = azurerm_eventgrid_system_topic.this.id
}

output "name" {
  description = "System topic name. Event subscriptions reference the topic by name and resource group."
  value       = azurerm_eventgrid_system_topic.this.name
}

output "principal_id" {
  description = "Object ID of the topic's system-assigned identity. Grant it roles on delivery and dead-letter destinations."
  value       = azurerm_eventgrid_system_topic.this.identity[0].principal_id
}
