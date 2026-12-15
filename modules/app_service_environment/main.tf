locals {
  cluster_settings = merge(
    {
      "DisableTls1.0"      = "1"
      "InternalEncryption" = "true"
    },
    var.cluster_settings,
  )
}

resource "azurerm_app_service_environment_v3" "this" {
  name                = var.name
  resource_group_name = var.resource_group_name
  subnet_id           = var.subnet_id
  tags                = var.tags

  internal_load_balancing_mode = var.internal_load_balancing_mode

  # The provider treats the two placement options as mutually exclusive, even when one is false.
  zone_redundant                         = var.dedicated_host_count == null ? var.zone_redundant : null
  dedicated_host_count                   = var.dedicated_host_count
  allow_new_private_endpoint_connections = var.allow_new_private_endpoint_connections
  remote_debugging_enabled               = false

  dynamic "cluster_setting" {
    for_each = local.cluster_settings

    content {
      name  = cluster_setting.key
      value = cluster_setting.value
    }
  }
}

# Platform logs only: an App Service Environment v3 publishes no metrics of its own
# (the plans and apps inside it do).
resource "azurerm_monitor_diagnostic_setting" "this" {
  name                       = "LOGANALYTICS-DIAGNOSTICS"
  target_resource_id         = azurerm_app_service_environment_v3.this.id
  log_analytics_workspace_id = var.log_analytics_workspace_id

  enabled_log {
    category_group = "allLogs"
  }
}
