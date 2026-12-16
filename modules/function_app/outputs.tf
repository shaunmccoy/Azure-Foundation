output "id" {
  description = "Function app resource ID."
  value       = local.id
}

output "name" {
  description = "Function app name."
  value       = local.name
}

output "default_hostname" {
  description = "Default host name of the app."
  value       = local.default_hostname
}

output "principal_id" {
  description = "Object ID of the app's system-assigned identity. Grant it roles on Key Vault, Application Insights and the resources its functions use."
  value       = local.principal_id
}

output "private_ip_address" {
  description = "Private IP of the app's private endpoint, or null without one."
  value       = one(azurerm_private_endpoint.this[*].private_service_connection[0].private_ip_address)
}
