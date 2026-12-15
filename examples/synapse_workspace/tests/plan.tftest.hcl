# Offline tests: no Azure credentials needed. Run with `terraform test`.
# The mocked IDs are known at plan time, so the provider checks that every ID handed from one
# module to the next has the right shape.
mock_provider "azurerm" {
  mock_data "azurerm_client_config" {
    defaults = {
      object_id = "00000000-0000-0000-0000-000000000003"
      tenant_id = "00000000-0000-0000-0000-000000000001"
    }
  }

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
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Network/privateDnsZones/privatelink.sql.azuresynapse.net"
    }
  }

  mock_resource "azurerm_storage_account" {
    override_during = plan
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Storage/storageAccounts/examplelabsynapse01"
    }
  }

  mock_resource "azurerm_storage_data_lake_gen2_filesystem" {
    override_during = plan
    defaults = {
      id = "https://examplelabsynapse01.dfs.core.windows.net/synapse"
    }
  }

  mock_resource "azurerm_synapse_workspace" {
    override_during = plan
    defaults = {
      id       = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Synapse/workspaces/example-lab-synapse-01"
      identity = { principal_id = "00000000-0000-0000-0000-000000000011" }
    }
  }
}

mock_provider "random" {}

mock_provider "time" {}

variables {
  subscription_id        = "00000000-0000-0000-0000-000000000000"
  synapse_workspace_name = "example-lab-synapse-01"
  storage_account_name   = "examplelabsynapse01"

  entra_administrator = {
    login     = "example-synapse-admins"
    object_id = "00000000-0000-0000-0000-000000000002"
    tenant_id = "00000000-0000-0000-0000-000000000001"
  }

  terraform_runner_subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/example-agents-rg/providers/Microsoft.Network/virtualNetworks/example-agents-vnet/subnets/Agents"
}

run "plans" {
  command = plan

  assert {
    condition     = azurerm_resource_group.this.name == "EXAMPLE-LAB-SYNAPSE-RG"
    error_message = "Unexpected resource group name."
  }

  assert {
    condition     = keys(module.synapse.private_ip_addresses) == ["Dev", "Sql", "SqlOnDemand"]
    error_message = "The workspace should get Dev, Sql and SqlOnDemand private endpoints."
  }

  assert {
    condition     = azurerm_role_assignment.terraform_runner.principal_id == "00000000-0000-0000-0000-000000000003" && module.synapse.sql_administrator_password_secret_id == null
    error_message = "Terraform's own identity gets the data role, and no SQL password is generated."
  }
}
