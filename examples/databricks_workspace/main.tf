# A VNet-injected Azure Databricks workspace with no public endpoint: cluster nodes get no
# public IPs, and the workspace is reached through private endpoints in the same network
# (the "simplified" private link layout). Self-contained: creates its own resource group,
# network, security group, workspace for logs and private DNS zone.
#
# Not included: an egress path for the cluster subnets (NAT gateway or firewall). Clusters need
# one to reach the Databricks artifact, log and metastore services before they can start.

locals {
  databricks_subnets = {
    DatabricksHost      = "10.0.0.0/24"
    DatabricksContainer = "10.0.1.0/24"
  }

  # The actions Azure Databricks asks for on a delegated subnet.
  databricks_delegation_actions = [
    "Microsoft.Network/virtualNetworks/subnets/join/action",
    "Microsoft.Network/virtualNetworks/subnets/prepareNetworkPolicies/action",
    "Microsoft.Network/virtualNetworks/subnets/unprepareNetworkPolicies/action",
  ]

  private_dns_zone = "privatelink.azuredatabricks.net"
}

resource "azurerm_resource_group" "this" {
  name     = "${var.name_prefix}-DATABRICKS-RG"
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
  address_space              = ["10.0.0.0/22"]
  log_analytics_workspace_id = module.log_analytics.id
  tags                       = var.tags

  subnets = merge(
    {
      for name, prefix in local.databricks_subnets : name => {
        address_prefixes   = [prefix]
        delegation         = "Microsoft.Databricks/workspaces"
        delegation_actions = local.databricks_delegation_actions
      }
    },
    { PrivateLink = { address_prefixes = ["10.0.2.0/24"] } },
  )
}

# Databricks refuses subnets without a security group, and adds the rules its clusters need
# to the group it is given. The module's SSH and RDP baseline has no purpose on these
# subnets, so the group starts empty.
module "network_security_group" {
  source = "../../modules/network_security_group"

  name                       = "${var.name_prefix}-DATABRICKS-NSG"
  resource_group_name        = azurerm_resource_group.this.name
  location                   = var.location
  default_rules_enabled      = false
  log_analytics_workspace_id = module.log_analytics.id
  tags                       = var.tags
}

resource "azurerm_subnet_network_security_group_association" "databricks" {
  for_each = local.databricks_subnets

  subnet_id                 = module.vnet.subnet_ids[each.key]
  network_security_group_id = module.network_security_group.id
}

module "private_dns" {
  source = "../../modules/private_dns"

  resource_group_name   = azurerm_resource_group.this.name
  zones                 = [local.private_dns_zone]
  virtual_network_links = { example = module.vnet.id }
  tags                  = var.tags
}

module "databricks" {
  source = "../../modules/databricks_workspace"

  name                        = "${var.name_prefix}-DATABRICKS"
  resource_group_name         = azurerm_resource_group.this.name
  location                    = var.location
  managed_resource_group_name = "${var.name_prefix}-DATABRICKS-MANAGED-RG"
  storage_account_sku_name    = "Standard_LRS"
  log_analytics_workspace_id  = module.log_analytics.id
  tags                        = var.tags

  virtual_network_id  = module.vnet.id
  public_subnet_name  = "DatabricksHost"
  private_subnet_name = "DatabricksContainer"

  public_subnet_network_security_group_association_id  = azurerm_subnet_network_security_group_association.databricks["DatabricksHost"].id
  private_subnet_network_security_group_association_id = azurerm_subnet_network_security_group_association.databricks["DatabricksContainer"].id

  # One endpoint carries the UI, the REST API and the clusters' control-plane traffic; the
  # other handles the single sign-on callback, and a region needs only one of those.
  private_endpoints = {
    ui_api = {
      subnet_id            = module.vnet.subnet_ids["PrivateLink"]
      private_dns_zone_ids = [module.private_dns.zone_ids[local.private_dns_zone]]
    }
    browser_authentication = {
      subnet_id            = module.vnet.subnet_ids["PrivateLink"]
      subresource_name     = "browser_authentication"
      private_dns_zone_ids = [module.private_dns.zone_ids[local.private_dns_zone]]
    }
  }
}
