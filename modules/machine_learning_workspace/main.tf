resource "azurerm_application_insights" "this" {
  name                = "${var.name}-APPINSIGHTS"
  resource_group_name = var.resource_group_name
  location            = var.location
  application_type    = "web"
  workspace_id        = var.log_analytics_workspace_id
  tags                = var.tags
}

resource "azurerm_machine_learning_workspace" "this" {
  name                = var.name
  resource_group_name = var.resource_group_name
  location            = var.location
  friendly_name       = var.friendly_name
  description         = var.description
  tags                = var.tags

  application_insights_id     = azurerm_application_insights.this.id
  key_vault_id                = var.key_vault_id
  storage_account_id          = var.storage_account_id
  storage_account_access_type = var.storage_account_access_type
  container_registry_id       = var.container_registry_id
  image_build_compute_name    = var.image_build_compute_name

  public_network_access_enabled = var.public_network_access_enabled
  high_business_impact          = var.high_business_impact
  v1_legacy_mode_enabled        = false

  # With a system-assigned identity Azure grants the workspace its roles on the storage
  # account, Key Vault and registry itself; the deploying identity needs Owner or
  # User Access Administrator on them.
  identity {
    type         = length(var.identity_ids) == 0 ? "SystemAssigned" : "SystemAssigned, UserAssigned"
    identity_ids = length(var.identity_ids) == 0 ? null : var.identity_ids
  }

  managed_network {
    isolation_mode = var.managed_network_isolation_mode
  }
}

resource "azurerm_machine_learning_workspace_network_outbound_rule_private_endpoint" "this" {
  for_each = var.outbound_private_endpoints

  name                = each.key
  workspace_id        = azurerm_machine_learning_workspace.this.id
  service_resource_id = each.value.service_resource_id
  sub_resource_target = each.value.sub_resource_target
  spark_enabled       = each.value.spark_enabled
}

resource "azurerm_machine_learning_workspace_network_outbound_rule_fqdn" "this" {
  for_each = var.outbound_fqdns

  name             = each.key
  workspace_id     = azurerm_machine_learning_workspace.this.id
  destination_fqdn = each.value
}

resource "azurerm_private_endpoint" "this" {
  count = var.private_endpoint == null ? 0 : 1

  name                = "PRIVATELINK-AML-${upper(var.name)}"
  location            = var.location
  resource_group_name = coalesce(var.private_endpoint_resource_group_name, var.resource_group_name)
  subnet_id           = var.private_endpoint.subnet_id
  tags                = var.tags

  private_service_connection {
    name                           = var.name
    private_connection_resource_id = azurerm_machine_learning_workspace.this.id
    is_manual_connection           = false
    subresource_names              = ["amlworkspace"]
  }

  # Registers the workspace, notebook and inference records in the central zones.
  dynamic "private_dns_zone_group" {
    for_each = length(var.private_endpoint.private_dns_zone_ids) == 0 ? [] : [var.private_endpoint.private_dns_zone_ids]

    content {
      name                 = "default"
      private_dns_zone_ids = private_dns_zone_group.value
    }
  }
}

resource "azurerm_monitor_diagnostic_setting" "this" {
  name                       = "LOGANALYTICS-DIAGNOSTICS"
  target_resource_id         = azurerm_machine_learning_workspace.this.id
  log_analytics_workspace_id = var.log_analytics_workspace_id

  enabled_log {
    category_group = "allLogs"
  }

  enabled_metric {
    category = "AllMetrics"
  }
}
