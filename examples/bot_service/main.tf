# An Azure Bot registration that authenticates with a user-assigned managed identity, so there
# is no app secret anywhere. The bot application itself is hosted elsewhere (for example with
# modules/web_app); attach the same identity to it and pass its URL as bot_endpoint.

resource "azurerm_resource_group" "this" {
  name     = "${var.name_prefix}-BOT-RG"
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

module "bot_identity" {
  source = "../../modules/managed_identity"

  name                = "${var.name_prefix}-BOT-IDENTITY"
  resource_group_name = azurerm_resource_group.this.name
  location            = var.location
  tags                = var.tags
}

module "bot" {
  source = "../../modules/bot_service"

  name                       = var.bot_name
  resource_group_name        = azurerm_resource_group.this.name
  sku                        = "F0"
  endpoint                   = var.bot_endpoint
  microsoft_app_id           = module.bot_identity.client_id
  microsoft_app_msi_id       = module.bot_identity.id
  microsoft_app_tenant_id    = var.tenant_id
  log_analytics_workspace_id = module.log_analytics.id
  tags                       = var.tags

  # Microsoft Teams, Web Chat and most other channels reach the bot over the public Bot
  # Service endpoints. Leave this off and add private_endpoints for a Direct Line-only bot.
  public_network_access_enabled = true
}
