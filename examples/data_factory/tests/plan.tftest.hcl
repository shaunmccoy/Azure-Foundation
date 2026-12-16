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
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Network/privateDnsZones/privatelink.datafactory.azure.net"
    }
  }

  mock_resource "azurerm_data_factory" {
    override_during = plan
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.DataFactory/factories/example-lab-adf-01"
    }
  }
}

variables {
  subscription_id   = "00000000-0000-0000-0000-000000000000"
  data_factory_name = "example-lab-adf-01"
}

run "plans" {
  command = plan

  assert {
    condition     = azurerm_resource_group.this.name == "EXAMPLE-LAB-DATA-FACTORY-RG"
    error_message = "Unexpected resource group name."
  }

  assert {
    condition     = keys(module.data_factory.private_ip_addresses) == ["dataFactory", "portal"]
    error_message = "The factory should get a private endpoint for the service and one for Studio."
  }

  assert {
    condition     = module.data_factory.managed_integration_runtime_name == "AutoResolveIntegrationRuntime"
    error_message = "The AutoResolve runtime should run in the managed virtual network."
  }
}
