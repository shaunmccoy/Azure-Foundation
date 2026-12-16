output "api_management_id" {
  description = "API Management service resource ID."
  value       = module.api_management.id
}

output "api_management_name" {
  description = "API Management service name."
  value       = module.api_management.name
}

output "gateway_url" {
  description = "Default gateway URL."
  value       = module.api_management.gateway_url
}

output "gateway_regional_urls" {
  description = "Regional gateway URL per region."
  value       = module.api_management.gateway_regional_urls
}

output "private_ip_addresses" {
  description = "Private gateway IPs per region."
  value       = module.api_management.private_ip_addresses
}

output "regional_backend_fqdns" {
  description = "Per-region private DNS names to use as Application Gateway backends."
  value       = { for region, record in azurerm_private_dns_a_record.gateway : region => trimsuffix(record.fqdn, ".") }
}

output "identity" {
  description = "Identity the service uses for Key Vault and telemetry."
  value       = module.api_management.identity
}

output "developer_portal_url" {
  description = "Developer portal URL."
  value       = module.api_management.developer_portal_url
}

output "api_routes" {
  description = "Per API and operation: HTTP method, gateway path and the Function App URL it forwards to."
  value       = { for name, api in module.function_api : name => api.routes }
}

output "subscription_key_secret_names" {
  description = "Key Vault secret holding each consumer's subscription key, per product."
  value       = { for name, product in module.api_product : name => product.subscription_key_secret_names }
}

output "gateway_base_url" {
  description = "Base URL consumers and the deployment checks call: the custom gateway host name with the default TLS binding, or the service's own host name."
  value       = try("https://${[for d in var.gateway_custom_domains : d.host_name if d.default_ssl_binding][0]}", module.api_management.gateway_url)
}
