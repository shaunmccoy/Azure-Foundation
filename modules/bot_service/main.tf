resource "azurerm_bot_service_azure_bot" "this" {
  name                = var.name
  resource_group_name = var.resource_group_name
  location            = var.location
  sku                 = var.sku
  display_name        = coalesce(var.display_name, var.name)
  endpoint            = var.endpoint
  tags                = var.tags

  microsoft_app_type      = var.microsoft_app_type
  microsoft_app_id        = var.microsoft_app_id
  microsoft_app_tenant_id = var.microsoft_app_tenant_id
  microsoft_app_msi_id    = var.microsoft_app_msi_id

  streaming_endpoint_enabled    = var.streaming_endpoint_enabled
  local_authentication_enabled  = var.local_authentication_enabled
  public_network_access_enabled = var.public_network_access_enabled
}

resource "azurerm_private_endpoint" "this" {
  for_each = var.private_endpoints

  name                = "PRIVATELINK-${upper(each.key)}-${upper(var.name)}"
  location            = var.private_endpoint_location
  resource_group_name = coalesce(var.private_endpoint_resource_group_name, var.resource_group_name)
  subnet_id           = each.value.subnet_id
  tags                = var.tags

  private_service_connection {
    name                           = "${var.name}-${each.key}"
    private_connection_resource_id = azurerm_bot_service_azure_bot.this.id
    is_manual_connection           = false
    subresource_names              = [each.key]
  }

  dynamic "private_dns_zone_group" {
    for_each = length(each.value.private_dns_zone_ids) == 0 ? [] : [each.value.private_dns_zone_ids]

    content {
      name                 = "default"
      private_dns_zone_ids = private_dns_zone_group.value
    }
  }
}

resource "azurerm_monitor_diagnostic_setting" "this" {
  name                       = "LOGANALYTICS-DIAGNOSTICS"
  target_resource_id         = azurerm_bot_service_azure_bot.this.id
  log_analytics_workspace_id = var.log_analytics_workspace_id

  enabled_log {
    category_group = "allLogs"
  }

  enabled_metric {
    category = "AllMetrics"
  }
}
