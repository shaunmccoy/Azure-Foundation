resource "azurerm_service_plan" "this" {
  name                = var.name
  resource_group_name = var.resource_group_name
  location            = var.location
  os_type             = var.os_type
  sku_name            = var.sku_name
  worker_count        = var.worker_count
  tags                = var.tags

  zone_balancing_enabled          = var.zone_balancing_enabled
  app_service_environment_id      = var.app_service_environment_id
  per_site_scaling_enabled        = var.per_site_scaling_enabled
  maximum_elastic_worker_count    = var.maximum_elastic_worker_count
  premium_plan_auto_scale_enabled = var.premium_plan_auto_scale_enabled

  # Scaling a plan inside an App Service Environment can take well over the default hour.
  timeouts {
    create = "2h"
    update = "2h"
  }
}

# Plans emit metrics only; they have no resource log categories.
resource "azurerm_monitor_diagnostic_setting" "this" {
  name                       = "LOGANALYTICS-DIAGNOSTICS"
  target_resource_id         = azurerm_service_plan.this.id
  log_analytics_workspace_id = var.log_analytics_workspace_id

  enabled_metric {
    category = "AllMetrics"
  }
}
