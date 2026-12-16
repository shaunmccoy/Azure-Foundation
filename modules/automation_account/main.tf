locals {
  schedules = merge([
    for runbook_name, runbook in var.runbooks : {
      for schedule_key, schedule in runbook.schedules :
      "${runbook_name}/${schedule_key}" => merge(schedule, { name = "${runbook_name}-${schedule_key}" })
    }
  ]...)
}

resource "azurerm_automation_account" "this" {
  name                = var.name
  location            = var.location
  resource_group_name = var.resource_group_name
  sku_name            = "Basic"
  tags                = var.tags

  local_authentication_enabled  = var.local_authentication_enabled
  public_network_access_enabled = var.public_network_access_enabled

  # Runbooks sign in with this identity (Connect-AzAccount -Identity); Run As accounts are retired.
  identity {
    type         = length(var.identity_ids) == 0 ? "SystemAssigned" : "SystemAssigned, UserAssigned"
    identity_ids = length(var.identity_ids) == 0 ? null : var.identity_ids
  }
}

resource "azurerm_automation_hybrid_runbook_worker_group" "this" {
  for_each = var.hybrid_worker_group_names

  name                    = each.value
  resource_group_name     = var.resource_group_name
  automation_account_name = azurerm_automation_account.this.name
}

resource "azurerm_automation_schedule" "this" {
  for_each = local.schedules

  name                    = each.value.name
  description             = each.value.description
  resource_group_name     = var.resource_group_name
  automation_account_name = azurerm_automation_account.this.name
  frequency               = each.value.frequency
  interval                = each.value.interval
  start_time              = each.value.start_time
  expiry_time             = each.value.expiry_time
  timezone                = each.value.timezone
  week_days               = each.value.week_days
  month_days              = each.value.month_days

  dynamic "monthly_occurrence" {
    for_each = each.value.monthly_occurrence == null ? [] : [each.value.monthly_occurrence]

    content {
      day        = monthly_occurrence.value.day
      occurrence = monthly_occurrence.value.occurrence
    }
  }
}

resource "azurerm_automation_runbook" "this" {
  for_each = var.runbooks

  name                     = each.key
  location                 = var.location
  resource_group_name      = var.resource_group_name
  automation_account_name  = azurerm_automation_account.this.name
  runbook_type             = each.value.runbook_type
  runtime_environment_name = each.value.runtime_environment_name
  description              = each.value.description
  content                  = each.value.content
  log_verbose              = each.value.log_verbose
  log_progress             = each.value.log_progress
  tags                     = var.tags

  # Schedule links are declared on the runbook itself: updating a runbook removes its
  # links, and the provider re-creates only the ones listed here.
  dynamic "job_schedule" {
    for_each = each.value.schedules

    content {
      schedule_name = azurerm_automation_schedule.this["${each.key}/${job_schedule.key}"].name
      parameters    = job_schedule.value.parameters
      run_on        = each.value.run_on
    }
  }

  depends_on = [azurerm_automation_hybrid_runbook_worker_group.this]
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
    private_connection_resource_id = azurerm_automation_account.this.id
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
  target_resource_id         = azurerm_automation_account.this.id
  log_analytics_workspace_id = var.log_analytics_workspace_id

  enabled_log {
    category_group = "allLogs"
  }

  enabled_metric {
    category = "AllMetrics"
  }
}
