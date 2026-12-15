# An Event Grid system topic for a storage account: the topic publishes the account's blob
# events (created, deleted, tier changed and so on) to whatever subscribes to it.
#
# The example stops at the topic. Add azurerm_eventgrid_system_topic_event_subscription
# resources for the destinations, and give the storage account a private endpoint (see
# examples/data_lake) before writing blobs to it: the account has no public endpoint.

resource "azurerm_resource_group" "this" {
  name     = "${var.name_prefix}-EVENT-GRID-RG"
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

module "storage" {
  source = "../../modules/storage_account"

  name                       = var.storage_account_name
  resource_group_name        = azurerm_resource_group.this.name
  location                   = var.location
  account_replication_type   = "LRS"
  log_analytics_workspace_id = module.log_analytics.id
  tags                       = var.tags
}

module "storage_events" {
  source = "../../modules/event_grid_system_topic"

  name                       = "${var.name_prefix}-STORAGE-EVENTS"
  resource_group_name        = azurerm_resource_group.this.name
  location                   = var.location
  source_resource_id         = module.storage.id
  topic_type                 = "Microsoft.Storage.StorageAccounts"
  log_analytics_workspace_id = module.log_analytics.id
  tags                       = var.tags
}
