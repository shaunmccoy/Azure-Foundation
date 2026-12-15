output "id" {
  description = "Application Insights component resource ID."
  value       = azurerm_application_insights.this.id
}

output "name" {
  description = "Application Insights component name."
  value       = azurerm_application_insights.this.name
}

output "app_id" {
  description = "Application ID, used by the query API."
  value       = azurerm_application_insights.this.app_id
}

# Tells an SDK where to send telemetry. With local authentication off (the default) it grants
# nothing by itself; it is marked sensitive because it embeds the instrumentation key.
output "connection_string" {
  description = "Connection string for SDKs and agents (APPLICATIONINSIGHTS_CONNECTION_STRING)."
  value       = azurerm_application_insights.this.connection_string
  sensitive   = true
}
