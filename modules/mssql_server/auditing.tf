# Server auditing covers every database on the server. With the Azure Monitor target, audit
# records leave through a diagnostic setting on the master database; no storage key is involved.
resource "azurerm_monitor_diagnostic_setting" "audit" {
  name                       = "LOGANALYTICS-AUDIT"
  target_resource_id         = "${azurerm_mssql_server.this.id}/databases/master"
  log_analytics_workspace_id = var.log_analytics_workspace_id

  enabled_log {
    category = "SQLSecurityAuditEvents"
  }

  enabled_log {
    category = "DevOpsOperationsAudit"
  }
}

resource "azurerm_mssql_server_extended_auditing_policy" "this" {
  server_id              = azurerm_mssql_server.this.id
  log_monitoring_enabled = true

  depends_on = [azurerm_monitor_diagnostic_setting.audit]
}

# Audits Microsoft support engineers' access to the server.
resource "azurerm_mssql_server_microsoft_support_auditing_policy" "this" {
  server_id              = azurerm_mssql_server.this.id
  log_monitoring_enabled = true

  depends_on = [azurerm_monitor_diagnostic_setting.audit]
}

resource "azurerm_monitor_diagnostic_setting" "database" {
  for_each = var.databases

  name                       = "LOGANALYTICS-DIAGNOSTICS"
  target_resource_id         = azurerm_mssql_database.this[each.key].id
  log_analytics_workspace_id = var.log_analytics_workspace_id

  # Explicit categories rather than allLogs: that group includes the audit categories, which
  # the master-database setting above already delivers for every database.
  dynamic "enabled_log" {
    for_each = toset(var.database_log_categories)

    content {
      category = enabled_log.value
    }
  }

  # SQL Database has no AllMetrics category.
  dynamic "enabled_metric" {
    for_each = toset(["Basic", "InstanceAndAppAdvanced", "WorkloadManagement"])

    content {
      category = enabled_metric.value
    }
  }
}
