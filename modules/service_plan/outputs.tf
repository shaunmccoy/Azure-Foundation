output "id" {
  description = "App Service plan resource ID."
  value       = azurerm_service_plan.this.id
}

output "name" {
  description = "App Service plan name."
  value       = azurerm_service_plan.this.name
}

output "os_type" {
  description = "Operating system of the plan; pass it to the web_app and function_app modules."
  value       = azurerm_service_plan.this.os_type
}
