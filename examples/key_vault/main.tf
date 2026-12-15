# A Key Vault that is reachable only through a private endpoint and authorises with Azure RBAC.
# Self-contained: creates its own resource group, network, workspace and private DNS zone.
#
# Secrets are read and written from inside the virtual network (or a network peered with it);
# the vault has no public endpoint.

resource "azurerm_resource_group" "this" {
  name     = "${var.name_prefix}-KEY-VAULT-RG"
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
  zones                 = ["privatelink.vaultcore.azure.net"]
  virtual_network_links = { example = module.vnet.id }
  tags                  = var.tags
}

module "key_vault" {
  source = "../../modules/key_vault_private"

  name                       = var.key_vault_name
  resource_group_name        = azurerm_resource_group.this.name
  location                   = var.location
  tenant_id                  = var.tenant_id
  private_endpoint_subnet_id = module.vnet.subnet_ids["PrivateLink"]
  private_dns_zone_ids       = [module.private_dns.zone_ids["privatelink.vaultcore.azure.net"]]
  soft_delete_retention_days = 7 # shortest allowed; purge protection keeps the name reserved this long after destroy
  log_analytics_workspace_id = module.log_analytics.id
  tags                       = var.tags

  role_assignments = {
    secrets_reader = {
      principal_id         = var.secrets_reader_principal_id
      role_definition_name = "Key Vault Secrets User"
    }
  }
}
