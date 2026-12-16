# A Recovery Services vault sized for a lab: locally redundant backup storage, so no
# cross-region restore. Production vaults keep the module's geo-redundant default.

resource "azurerm_resource_group" "this" {
  name     = "${var.name_prefix}-RECOVERY-VAULT-RG"
  location = var.location
  tags     = var.tags
}

module "log_analytics" {
  source = "../../modules/log_analytics"

  name                = "${var.name_prefix}-LOGS"
  resource_group_name = azurerm_resource_group.this.name
  location            = var.location
  retention_in_days   = 30
  sentinel_enabled    = false
  tags                = var.tags
}

module "recovery_vault" {
  source = "../../modules/recovery_vault"

  name                       = "${var.name_prefix}-RECOVERY-VAULT"
  resource_group_name        = azurerm_resource_group.this.name
  location                   = var.location
  storage_mode_type          = "LocallyRedundant"
  log_analytics_workspace_id = module.log_analytics.id
  tags                       = var.tags
}
