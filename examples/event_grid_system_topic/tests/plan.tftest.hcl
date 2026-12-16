# Offline tests: no Azure credentials needed. Run with `terraform test`.
# The mocked IDs are known at plan time, so the provider checks that every ID handed from one
# module to the next has the right shape.
mock_provider "azurerm" {
  mock_resource "azurerm_log_analytics_workspace" {
    override_during = plan
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.OperationalInsights/workspaces/logs"
    }
  }

  mock_resource "azurerm_storage_account" {
    override_during = plan
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Storage/storageAccounts/examplelabevents01"
    }
  }

  mock_resource "azurerm_eventgrid_system_topic" {
    override_during = plan
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.EventGrid/systemTopics/EXAMPLE-LAB-STORAGE-EVENTS"
    }
  }
}

variables {
  subscription_id      = "00000000-0000-0000-0000-000000000000"
  storage_account_name = "examplelabevents01"
}

run "plans" {
  command = plan

  assert {
    condition     = azurerm_resource_group.this.name == "EXAMPLE-LAB-EVENT-GRID-RG"
    error_message = "Unexpected resource group name."
  }

  assert {
    condition     = module.storage_events.name == "EXAMPLE-LAB-STORAGE-EVENTS"
    error_message = "The topic name should derive from name_prefix."
  }
}
