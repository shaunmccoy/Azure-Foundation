output "id" {
  description = "Storage account resource ID."
  value       = module.storage_account.id
}

output "name" {
  description = "Storage account name."
  value       = module.storage_account.name
}

output "backend_config" {
  description = "Values for `terraform init -backend-config=...`. Add your own `key` per configuration."
  value = {
    resource_group_name  = var.resource_group_name
    storage_account_name = module.storage_account.name
    container_name       = var.container_name
    use_azuread_auth     = true
  }
}
