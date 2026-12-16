# Offline tests: no Azure credentials needed. Run with `terraform test`.
# The mocked IDs are known at plan time, so the provider checks that every ID handed from one
# module to the next has the right shape.
mock_provider "azurerm" {
  mock_resource "azurerm_log_analytics_workspace" {
    override_during = plan
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.OperationalInsights/workspaces/EXAMPLE-LAB-LOGS"
    }
  }
}

variables {
  subscription_id = "00000000-0000-0000-0000-000000000000"
}

run "plans" {
  command = plan

  assert {
    condition     = module.log_analytics.name == "EXAMPLE-LAB-LOGS"
    error_message = "The workspace name should derive from name_prefix."
  }

  assert {
    condition     = length(module.log_analytics.solution_ids) == 2
    error_message = "Both gallery solutions should be planned."
  }
}
