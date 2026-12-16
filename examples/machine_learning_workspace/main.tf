# An Azure Machine Learning workspace with no public endpoint, on a private storage account
# and a private Key Vault. Compute runs in the workspace's managed virtual network; people
# reach the workspace, studio and the data through private endpoints in the example's network.
# Self-contained: creates its own resource group, network, workspace for logs and DNS zones.
#
# No container registry is passed: Azure creates one the first time an environment is built.

locals {
  private_dns_zones = {
    blob      = "privatelink.blob.core.windows.net"
    file      = "privatelink.file.core.windows.net"
    vault     = "privatelink.vaultcore.azure.net"
    api       = "privatelink.api.azureml.ms"
    notebooks = "privatelink.notebooks.azure.net"
  }
}

resource "azurerm_resource_group" "this" {
  name     = "${var.name_prefix}-MACHINE-LEARNING-RG"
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
    PrivateLink = { address_prefixes = ["10.0.0.0/26"] }
  }
}

module "private_dns" {
  source = "../../modules/private_dns"

  resource_group_name   = azurerm_resource_group.this.name
  zones                 = values(local.private_dns_zones)
  virtual_network_links = { example = module.vnet.id }
  tags                  = var.tags
}

module "storage" {
  source = "../../modules/storage_account"

  name                       = var.storage_account_name
  resource_group_name        = azurerm_resource_group.this.name
  location                   = var.location
  account_replication_type   = "LRS"
  log_analytics_workspace_id = module.log_analytics.id
  tags                       = var.tags

  # Machine Learning is on the storage firewall's trusted-services list; this lets the
  # workspace service through. Everyone else still needs the private endpoints.
  allow_azure_services = true

  private_endpoints = {
    for subresource in ["blob", "file"] : subresource => {
      subnet_id            = module.vnet.subnet_ids["PrivateLink"]
      private_dns_zone_ids = [module.private_dns.zone_ids[local.private_dns_zones[subresource]]]
    }
  }
}

module "key_vault" {
  source = "../../modules/key_vault_private"

  name                       = var.key_vault_name
  resource_group_name        = azurerm_resource_group.this.name
  location                   = var.location
  tenant_id                  = var.tenant_id
  private_endpoint_subnet_id = module.vnet.subnet_ids["PrivateLink"]
  private_dns_zone_ids       = [module.private_dns.zone_ids[local.private_dns_zones["vault"]]]
  soft_delete_retention_days = 7 # shortest allowed; purge protection keeps the name reserved this long after destroy
  log_analytics_workspace_id = module.log_analytics.id
  tags                       = var.tags
}

module "machine_learning" {
  source = "../../modules/machine_learning_workspace"

  name                       = "${var.name_prefix}-ML"
  resource_group_name        = azurerm_resource_group.this.name
  location                   = var.location
  storage_account_id         = module.storage.id
  key_vault_id               = module.key_vault.id
  log_analytics_workspace_id = module.log_analytics.id
  tags                       = var.tags

  private_endpoint = {
    subnet_id = module.vnet.subnet_ids["PrivateLink"]
    private_dns_zone_ids = [
      module.private_dns.zone_ids[local.private_dns_zones["api"]],
      module.private_dns.zone_ids[local.private_dns_zones["notebooks"]],
    ]
  }
}
