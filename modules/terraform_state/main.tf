# Remote state for the azurerm backend with `use_azuread_auth = true`: no access keys, blob
# versioning and soft delete to recover a damaged state file, and a lock against deletion.
module "storage_account" {
  source = "../storage_account"

  name                       = var.name
  resource_group_name        = var.resource_group_name
  location                   = var.location
  account_replication_type   = var.account_replication_type
  blob_versioning_enabled    = true
  blob_delete_retention_days = 90
  containers                 = [var.container_name]
  virtual_network_subnet_ids = var.allowed_subnet_ids
  private_endpoints          = var.private_endpoint == null ? {} : { blob = var.private_endpoint }
  log_analytics_workspace_id = var.log_analytics_workspace_id
  tags                       = var.tags
}

resource "azurerm_role_assignment" "contributor" {
  for_each = var.contributor_principal_ids

  scope                = module.storage_account.container_ids[var.container_name]
  role_definition_name = "Storage Blob Data Contributor"
  principal_id         = each.value
}

resource "azurerm_management_lock" "this" {
  count = var.delete_lock_enabled ? 1 : 0

  name       = "${var.name}-DO-NOT-DELETE"
  scope      = module.storage_account.id
  lock_level = "CanNotDelete"
  notes      = "Terraform state. Deleting this account orphans every resource it tracks."
}
