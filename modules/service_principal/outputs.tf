output "id" {
  description = "Service principal resource ID (/servicePrincipals/<object ID>)."
  value       = azuread_service_principal.this.id
}

output "name" {
  description = "Display name of the app registration and service principal."
  value       = azuread_application.this.display_name
}

output "client_id" {
  description = "Client (application) ID that the workload signs in with."
  value       = azuread_application.this.client_id
}

output "object_id" {
  description = "Object ID of the service principal. Use it as principal_id in role assignments."
  value       = azuread_service_principal.this.object_id
}

output "application_id" {
  description = "App registration resource ID (/applications/<object ID>)."
  value       = azuread_application.this.id
}

output "client_secret_key_vault_secret_id" {
  description = "Versionless ID of the Key Vault secret that holds the client secret, or null when none was requested. The secret value itself is never output."
  value       = one(azurerm_key_vault_secret.client_secret[*].versionless_id)
}
