output "id" {
  description = "API resource ID."
  value       = azurerm_api_management_api.this.id
}

output "name" {
  description = "API identifier."
  value       = azurerm_api_management_api.this.name
}

output "path" {
  description = "URL suffix of the API on the gateway."
  value       = azurerm_api_management_api.this.path
}

output "routes" {
  description = "What each operation maps to: method, gateway path and Function App URL in the default region."
  value = {
    for id, op in azurerm_api_management_api_operation.this : id => {
      method       = op.method
      gateway_path = "/${var.path}${op.url_template}"
      backend_url  = "${var.backend.url}${op.url_template}"
    }
  }
}
