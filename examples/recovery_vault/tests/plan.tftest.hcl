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

  mock_resource "azurerm_recovery_services_vault" {
    override_during = plan
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.RecoveryServices/vaults/EXAMPLE-LAB-RECOVERY-VAULT"
    }
  }
}

variables {
  subscription_id = "00000000-0000-0000-0000-000000000000"
}

run "plans" {
  command = plan

  assert {
    condition     = azurerm_resource_group.this.name == "EXAMPLE-LAB-RECOVERY-VAULT-RG"
    error_message = "Unexpected resource group name."
  }

  assert {
    condition     = module.recovery_vault.name == "EXAMPLE-LAB-RECOVERY-VAULT"
    error_message = "The vault name should derive from name_prefix."
  }
}
