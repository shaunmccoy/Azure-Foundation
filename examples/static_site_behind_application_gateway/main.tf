# A private static website on a storage account, published through an Application Gateway.
# Self-contained: creates its own resource group, network, workspace and private DNS zone.
#
# After applying, upload the site with Entra ID auth from a machine inside the network:
#   az storage blob upload-batch --auth-mode login --account-name <name> -d '$web' -s ./html

resource "azurerm_resource_group" "this" {
  name     = "${var.name_prefix}-STATIC-SITE-RG"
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

  subnets = {
    AppGateway  = { address_prefixes = ["10.0.0.0/24"] }
    PrivateLink = { address_prefixes = ["10.0.1.0/24"] }
  }
}

module "private_dns" {
  source = "../../modules/private_dns"

  resource_group_name   = azurerm_resource_group.this.name
  zones                 = ["privatelink.web.core.windows.net"]
  virtual_network_links = { example = module.vnet.id }
  tags                  = var.tags
}

module "site" {
  source = "../../modules/storage_account"

  name                       = var.storage_account_name
  resource_group_name        = azurerm_resource_group.this.name
  location                   = var.location
  log_analytics_workspace_id = module.log_analytics.id
  tags                       = var.tags

  static_website = {
    index_document     = "index.html"
    error_404_document = "404.html"
  }

  private_endpoints = {
    web = {
      subnet_id            = module.vnet.subnet_ids["PrivateLink"]
      private_dns_zone_ids = [module.private_dns.zone_ids["privatelink.web.core.windows.net"]]
    }
  }
}

module "public_ip" {
  source = "../../modules/public_ip"

  name                       = "${var.name_prefix}-APP-GATEWAY-PUBLIC-IP"
  resource_group_name        = azurerm_resource_group.this.name
  location                   = var.location
  log_analytics_workspace_id = module.log_analytics.id
  tags                       = var.tags
}

module "application_gateway" {
  source = "../../modules/application_gateway"

  name                       = "${var.name_prefix}-APP-GATEWAY"
  resource_group_name        = azurerm_resource_group.this.name
  location                   = var.location
  subnet_id                  = module.vnet.subnet_ids["AppGateway"]
  public_ip_address_id       = module.public_ip.id
  min_capacity               = 1
  max_capacity               = 2
  log_analytics_workspace_id = module.log_analytics.id
  tags                       = var.tags

  # Plain HTTP keeps the example free of certificates. Real sites add an Https listener with a
  # Key Vault certificate and turn this listener into a redirect (see configs/hub-appgateway).
  listeners = {
    http = { port = 80, protocol = "Http" }
  }

  backend_pools = {
    site = { fqdns = [module.site.primary_web_host] }
  }

  backend_settings = {
    site = { pick_host_name_from_backend_address = true, probe_name = "site" }
  }

  probes = {
    site = { path = "/" }
  }

  routing_rules = {
    site = { priority = 100, listener_name = "http", backend_pool_name = "site", backend_settings_name = "site" }
  }
}
