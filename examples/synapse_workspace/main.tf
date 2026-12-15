# A Synapse workspace with Entra ID-only authentication, a managed virtual network and no
# public endpoint, on a new Data Lake Gen2 account, with private endpoints for its SQL and
# development endpoints. Creates its own resource group, network, workspace for logs and
# private DNS zones. No dedicated SQL pool is created; the serverless pool is built in.
#
# The Synapse module creates the workspace's file system through the storage data plane, so
# the identity running Terraform needs a data role on the new account and a network path to
# it. The example grants the role itself and opens the account's firewall to the subnet in
# terraform_runner_subnet_id; that subnet is the one thing it does not create.

locals {
  # Dedicated (Sql) and serverless (SqlOnDemand) endpoints share one zone.
  private_dns_zones = {
    Sql         = "privatelink.sql.azuresynapse.net"
    SqlOnDemand = "privatelink.sql.azuresynapse.net"
    Dev         = "privatelink.dev.azuresynapse.net"
  }
}

data "azurerm_client_config" "current" {}

resource "azurerm_resource_group" "this" {
  name     = "${var.name_prefix}-SYNAPSE-RG"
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
  zones                 = distinct(values(local.private_dns_zones))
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
  log_analytics_workspace_id     = module.log_analytics.id
  tags                           = var.tags

  # Synapse is on the storage firewall's trusted-services list: this lets the workspace's
  # identity (and so the serverless SQL pool) through. Terraform comes in from its own subnet.
  allow_azure_services       = true
  virtual_network_subnet_ids = [var.terraform_runner_subnet_id]
}

resource "azurerm_role_assignment" "terraform_runner" {
  scope                = module.data_lake.id
  role_definition_name = "Storage Blob Data Owner"
  principal_id         = data.azurerm_client_config.current.object_id
}

# A new data-plane role takes a while to reach the storage service; without the pause the
# first apply can fail with a 403 on the file system.
resource "time_sleep" "role_propagation" {
  create_duration = "90s"

  depends_on = [azurerm_role_assignment.terraform_runner]
}

module "synapse" {
  source = "../../modules/synapse_workspace"

  name                        = var.synapse_workspace_name
  resource_group_name         = azurerm_resource_group.this.name
  location                    = var.location
  managed_resource_group_name = "${var.name_prefix}-SYNAPSE-MANAGED-RG"
  storage_account_id          = module.data_lake.id
  entra_administrator         = var.entra_administrator
  log_analytics_workspace_id  = module.log_analytics.id
  tags                        = var.tags

  private_endpoints = {
    for subresource, zone in local.private_dns_zones : subresource => {
      subnet_id            = module.vnet.subnet_ids["PrivateLink"]
      private_dns_zone_ids = [module.private_dns.zone_ids[zone]]
    }
  }

  depends_on = [time_sleep.role_propagation]
}
