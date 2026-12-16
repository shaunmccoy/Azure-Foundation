# A Data Lake Storage Gen2 account (hierarchical namespace) with one file system and no public
# endpoint. Self-contained: creates its own resource group, network, workspace and DNS zones.
#
# Data Lake clients call the dfs endpoint and, for some operations, the blob endpoint, so both
# get a private endpoint. Access is by Entra ID role (for example Storage Blob Data
# Contributor); shared keys are off.

locals {
  private_dns_zones = {
    dfs  = "privatelink.dfs.core.windows.net"
    blob = "privatelink.blob.core.windows.net"
  }
}

resource "azurerm_resource_group" "this" {
  name     = "${var.name_prefix}-DATA-LAKE-RG"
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

module "vnet" {
  source = "../../modules/vnet"

  name                       = "${var.name_prefix}-VNET"
  resource_group_name        = azurerm_resource_group.this.name
  location                   = var.location
  address_space              = ["10.0.0.0/24"]
  log_analytics_workspace_id = module.log_analytics.id
  tags                       = var.tags

  subnets = {
    PrivateLink = { address_prefixes = ["10.0.0.0/27"] }
  }
}

module "private_dns" {
  source = "../../modules/private_dns"

  resource_group_name   = azurerm_resource_group.this.name
  zones                 = values(local.private_dns_zones)
  virtual_network_links = { example = module.vnet.id }
  tags                  = var.tags
}

module "data_lake" {
  source = "../../modules/storage_account"

  name                           = var.storage_account_name
  resource_group_name            = azurerm_resource_group.this.name
  location                       = var.location
  account_replication_type       = "LRS"
  hierarchical_namespace_enabled = true
  containers                     = ["data"]
  log_analytics_workspace_id     = module.log_analytics.id
  tags                           = var.tags

  private_endpoints = {
    for subresource, zone in local.private_dns_zones : subresource => {
      subnet_id            = module.vnet.subnet_ids["PrivateLink"]
      private_dns_zone_ids = [module.private_dns.zone_ids[zone]]
    }
  }
}
