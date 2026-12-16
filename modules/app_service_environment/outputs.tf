output "id" {
  description = "App Service Environment resource ID. Pass it to the service_plan module."
  value       = azurerm_app_service_environment_v3.this.id
}

output "name" {
  description = "App Service Environment name."
  value       = azurerm_app_service_environment_v3.this.name
}

output "location" {
  description = "Region of the environment (taken from the subnet's virtual network)."
  value       = azurerm_app_service_environment_v3.this.location
}

output "dns_suffix" {
  description = "DNS suffix of the apps, <name>.appserviceenvironment.net. Create a private DNS zone with this name for an ILB environment."
  value       = azurerm_app_service_environment_v3.this.dns_suffix
}

output "internal_inbound_ip_addresses" {
  description = "Internal load balancer addresses (ILB mode). Point the private DNS zone's *, @ and *.scm records here."
  value       = azurerm_app_service_environment_v3.this.internal_inbound_ip_addresses
}

output "external_inbound_ip_addresses" {
  description = "Public inbound addresses (internal_load_balancing_mode = \"None\")."
  value       = azurerm_app_service_environment_v3.this.external_inbound_ip_addresses
}

output "outbound_ip_addresses" {
  description = "Outbound addresses of the environment, for firewall allow lists."
  value = distinct(concat(
    azurerm_app_service_environment_v3.this.linux_outbound_ip_addresses,
    azurerm_app_service_environment_v3.this.windows_outbound_ip_addresses,
  ))
}
