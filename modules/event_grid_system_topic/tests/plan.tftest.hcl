# Offline tests: no Azure credentials needed. Run with `terraform test`.
mock_provider "azurerm" {
  mock_resource "azurerm_eventgrid_system_topic" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.EventGrid/systemTopics/example-events"
    }
  }
}

variables {
  name                       = "example-events"
  resource_group_name        = "rg"
  location                   = "centralus"
  source_resource_id         = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Storage/storageAccounts/examplestorage01"
  topic_type                 = "Microsoft.Storage.StorageAccounts"
  log_analytics_workspace_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.OperationalInsights/workspaces/logs"
}

run "defaults" {
  command = plan

  assert {
    condition     = azurerm_eventgrid_system_topic.this.topic_type == "Microsoft.Storage.StorageAccounts"
    error_message = "The topic type should be passed through."
  }

  assert {
    condition     = azurerm_eventgrid_system_topic.this.identity[0].type == "SystemAssigned"
    error_message = "The topic should have a system-assigned identity for keyless delivery."
  }

  assert {
    condition     = azurerm_monitor_diagnostic_setting.this.log_analytics_workspace_id == var.log_analytics_workspace_id
    error_message = "Diagnostics should go to the Log Analytics workspace."
  }
}

run "with_user_assigned_identity" {
  command = plan

  variables {
    identity_ids = ["/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.ManagedIdentity/userAssignedIdentities/example-identity"]
  }

  assert {
    condition     = azurerm_eventgrid_system_topic.this.identity[0].type == "SystemAssigned, UserAssigned"
    error_message = "Both identity kinds should be attached when identity_ids is set."
  }
}

run "rejects_resource_type_with_slash" {
  command = plan

  variables {
    topic_type = "Microsoft.Storage/storageAccounts"
  }

  expect_failures = [var.topic_type]
}
