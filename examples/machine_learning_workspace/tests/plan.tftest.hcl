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

  mock_resource "azurerm_virtual_network" {
    override_during = plan
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/vnet"
    }
  }

  mock_resource "azurerm_subnet" {
    override_during = plan
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/vnet/subnets/PrivateLink"
    }
  }

  mock_resource "azurerm_private_dns_zone" {
    override_during = plan
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Network/privateDnsZones/privatelink.api.azureml.ms"
    }
  }

  mock_resource "azurerm_storage_account" {
    override_during = plan
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Storage/storageAccounts/examplelabml01"
    }
  }

  mock_resource "azurerm_key_vault" {
    override_during = plan
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.KeyVault/vaults/example-lab-ml-kv-01"
    }
  }

  mock_resource "azurerm_application_insights" {
    override_during = plan
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Insights/components/EXAMPLE-LAB-ML-APPINSIGHTS"
    }
  }

  mock_resource "azurerm_machine_learning_workspace" {
    override_during = plan
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.MachineLearningServices/workspaces/EXAMPLE-LAB-ML"
    }
  }
}

variables {
  subscription_id      = "00000000-0000-0000-0000-000000000000"
  tenant_id            = "00000000-0000-0000-0000-000000000001"
  storage_account_name = "examplelabml01"
  key_vault_name       = "example-lab-ml-kv-01"
}

run "plans" {
  command = plan

  assert {
    condition     = module.machine_learning.name == "EXAMPLE-LAB-ML"
    error_message = "The workspace name should derive from name_prefix."
  }

  assert {
    condition     = keys(module.storage.private_ip_addresses) == ["blob", "file"]
    error_message = "The workspace's storage account needs blob and file private endpoints."
  }
}
