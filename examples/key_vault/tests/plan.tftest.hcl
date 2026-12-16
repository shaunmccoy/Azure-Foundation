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
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Network/privateDnsZones/privatelink.vaultcore.azure.net"
    }
  }

  mock_resource "azurerm_key_vault" {
    override_during = plan
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.KeyVault/vaults/example-lab-kv-01"
    }
  }
}

variables {
  subscription_id             = "00000000-0000-0000-0000-000000000000"
  tenant_id                   = "00000000-0000-0000-0000-000000000001"
  key_vault_name              = "example-lab-kv-01"
  secrets_reader_principal_id = "00000000-0000-0000-0000-000000000002"
}

run "plans" {
  command = plan

  assert {
    condition     = azurerm_resource_group.this.name == "EXAMPLE-LAB-KEY-VAULT-RG"
    error_message = "Unexpected resource group name."
  }

  assert {
    condition     = module.key_vault.name == "example-lab-kv-01" && endswith(module.key_vault.id, "/vaults/example-lab-kv-01")
    error_message = "The vault should take its name from key_vault_name."
  }
}
