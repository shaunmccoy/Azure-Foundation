# Identity the workspace uses to reach its own storage account once the firewall is closed.
resource "azurerm_databricks_access_connector" "this" {
  count = var.default_storage_firewall_enabled ? 1 : 0

  name                = "${var.name}-ACCESS-CONNECTOR"
  resource_group_name = var.resource_group_name
  location            = var.location
  tags                = var.tags

  identity {
    type = "SystemAssigned"
  }
}

resource "azurerm_databricks_workspace" "this" {
  name                        = var.name
  resource_group_name         = var.resource_group_name
  location                    = var.location
  sku                         = var.sku
  managed_resource_group_name = var.managed_resource_group_name
  tags                        = var.tags

  public_network_access_enabled = var.public_network_access_enabled
  network_security_group_rules_required = coalesce(
    var.network_security_group_rules_required,
    var.public_network_access_enabled ? "AllRules" : "NoAzureDatabricksRules",
  )

  # The provider accepts the firewall flag only together with an access connector.
  default_storage_firewall_enabled  = var.default_storage_firewall_enabled ? true : null
  access_connector_id               = one(azurerm_databricks_access_connector.this[*].id)
  infrastructure_encryption_enabled = var.infrastructure_encryption_enabled

  custom_parameters {
    # Secure cluster connectivity: cluster nodes get no public IPs.
    no_public_ip        = true
    virtual_network_id  = var.virtual_network_id
    public_subnet_name  = var.public_subnet_name
    private_subnet_name = var.private_subnet_name

    public_subnet_network_security_group_association_id  = var.public_subnet_network_security_group_association_id
    private_subnet_network_security_group_association_id = var.private_subnet_network_security_group_association_id

    storage_account_name     = var.storage_account_name
    storage_account_sku_name = var.storage_account_sku_name
  }
}

resource "azurerm_private_endpoint" "this" {
  for_each = var.private_endpoints

  name                = "PRIVATELINK-${upper(each.key)}-${upper(var.name)}"
  location            = var.location
  resource_group_name = coalesce(var.private_endpoint_resource_group_name, var.resource_group_name)
  subnet_id           = each.value.subnet_id
  tags                = var.tags

  private_service_connection {
    name                           = "${var.name}-${each.key}"
    private_connection_resource_id = azurerm_databricks_workspace.this.id
    is_manual_connection           = false
    subresource_names              = [each.value.subresource_name]
  }

  dynamic "private_dns_zone_group" {
    for_each = length(each.value.private_dns_zone_ids) == 0 ? [] : [each.value.private_dns_zone_ids]

    content {
      name                 = "default"
      private_dns_zone_ids = private_dns_zone_group.value
    }
  }
}

# Databricks emits diagnostic logs on the premium SKU only, and has no platform metrics.
resource "azurerm_monitor_diagnostic_setting" "this" {
  count = var.sku == "premium" ? 1 : 0

  name                       = "LOGANALYTICS-DIAGNOSTICS"
  target_resource_id         = azurerm_databricks_workspace.this.id
  log_analytics_workspace_id = var.log_analytics_workspace_id

  enabled_log {
    category_group = "allLogs"
  }
}
