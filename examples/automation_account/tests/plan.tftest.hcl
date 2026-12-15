# Offline tests: no Azure credentials needed. Run with `terraform test`.
# The mocked IDs are known at plan time, so the provider checks that every ID handed from one
# module to the next has the right shape.
mock_provider "azurerm" {
  mock_resource "azurerm_resource_group" {
    override_during = plan
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg"
    }
  }

  mock_resource "azurerm_log_analytics_workspace" {
    override_during = plan
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.OperationalInsights/workspaces/logs"
    }
  }

  mock_resource "azurerm_automation_account" {
    override_during = plan
    defaults = {
      id       = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Automation/automationAccounts/EXAMPLE-LAB-AUTOMATION"
      identity = { principal_id = "00000000-0000-0000-0000-000000000011" }
    }
  }
}

variables {
  subscription_id = "00000000-0000-0000-0000-000000000000"
}

run "plans" {
  command = plan

  assert {
    condition     = module.automation_account.name == "EXAMPLE-LAB-AUTOMATION"
    error_message = "The account name should derive from name_prefix."
  }

  assert {
    condition     = keys(module.automation_account.runbook_ids) == ["Get-ResourceGroupSummary"]
    error_message = "The example should publish exactly one runbook."
  }

  assert {
    condition     = azurerm_role_assignment.runbook_reader.principal_id == "00000000-0000-0000-0000-000000000011"
    error_message = "The Reader role should go to the account's managed identity."
  }
}
