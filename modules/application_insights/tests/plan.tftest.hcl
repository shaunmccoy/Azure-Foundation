# Offline tests: no Azure credentials needed. Run with `terraform test`.
mock_provider "azurerm" {
  mock_resource "azurerm_application_insights" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Insights/components/example-appinsights"
    }
  }
}

variables {
  name                       = "example-appinsights"
  resource_group_name        = "rg"
  location                   = "centralus"
  log_analytics_workspace_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.OperationalInsights/workspaces/logs"

  private_link_scope = {
    name                = "example-ampls"
    resource_group_name = "monitor-rg"
  }
}

run "private_by_default" {
  command = plan

  assert {
    condition     = azurerm_application_insights.this.workspace_id == var.log_analytics_workspace_id
    error_message = "The component should be workspace-based."
  }

  assert {
    condition     = !azurerm_application_insights.this.local_authentication_enabled
    error_message = "Instrumentation-key-only ingestion should be off by default."
  }

  assert {
    condition     = !azurerm_application_insights.this.internet_ingestion_enabled && !azurerm_application_insights.this.internet_query_enabled
    error_message = "Public ingestion and query should be off by default."
  }

  assert {
    condition     = length(azurerm_monitor_private_link_scoped_service.this) == 1 && azurerm_monitor_private_link_scoped_service.this[0].scope_name == "example-ampls"
    error_message = "The component should be linked to the private link scope."
  }

  assert {
    condition     = azurerm_application_insights.this.ip_masking_enabled && azurerm_application_insights.this.retention_in_days == 90
    error_message = "Client IPs should be masked and retention should be 90 days by default."
  }
}

run "public_endpoints_with_role_assignment" {
  command = plan

  variables {
    private_link_scope         = null
    internet_ingestion_enabled = true
    internet_query_enabled     = true

    role_assignments = {
      app = { principal_id = "00000000-0000-0000-0000-0000000000aa", role_definition_name = "Monitoring Metrics Publisher" }
    }
  }

  assert {
    condition     = length(azurerm_monitor_private_link_scoped_service.this) == 0
    error_message = "No scope link should be created without private_link_scope."
  }

  assert {
    condition     = azurerm_role_assignment.this["app"].role_definition_name == "Monitoring Metrics Publisher"
    error_message = "The sender should be granted Monitoring Metrics Publisher."
  }
}

run "rejects_unreachable_component" {
  command = plan

  variables {
    private_link_scope = null
  }

  expect_failures = [var.private_link_scope]
}

run "rejects_unsupported_retention" {
  command = plan

  variables {
    retention_in_days = 45
  }

  expect_failures = [var.retention_in_days]
}

run "rejects_unknown_application_type" {
  command = plan

  variables {
    application_type = "desktop"
  }

  expect_failures = [var.application_type]
}
