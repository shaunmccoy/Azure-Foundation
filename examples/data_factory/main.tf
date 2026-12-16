# A Data Factory with a managed virtual network and no public endpoint, reached through
# private endpoints for the service (dataFactory) and for Data Factory Studio (portal).
# Self-contained: creates its own resource group, network, workspace and private DNS zones.
#
# The factory starts in live mode. Add azure_devops_repo or github_repo to connect it to Git.

locals {
  private_dns_zones = {
    dataFactory = "privatelink.datafactory.azure.net"
    portal      = "privatelink.adf.azure.com"
  }
}

resource "azurerm_resource_group" "this" {
  name     = "${var.name_prefix}-DATA-FACTORY-RG"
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

module "data_factory" {
  source = "../../modules/data_factory"

  name                       = var.data_factory_name
  resource_group_name        = azurerm_resource_group.this.name
  location                   = var.location
  log_analytics_workspace_id = module.log_analytics.id
  tags                       = var.tags

  private_endpoints = {
    for subresource, zone in local.private_dns_zones : subresource => {
      subnet_id            = module.vnet.subnet_ids["PrivateLink"]
      private_dns_zone_ids = [module.private_dns.zone_ids[zone]]
    }
  }
}
