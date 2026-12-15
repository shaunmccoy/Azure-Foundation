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
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/vnet/subnets/DatabricksHost"
    }
  }

  mock_resource "azurerm_network_security_group" {
    override_during = plan
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Network/networkSecurityGroups/EXAMPLE-LAB-DATABRICKS-NSG"
    }
  }

  mock_resource "azurerm_subnet_network_security_group_association" {
    override_during = plan
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/vnet/subnets/DatabricksHost"
    }
  }

  mock_resource "azurerm_private_dns_zone" {
    override_during = plan
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Network/privateDnsZones/privatelink.azuredatabricks.net"
    }
  }

  mock_resource "azurerm_databricks_workspace" {
    override_during = plan
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Databricks/workspaces/EXAMPLE-LAB-DATABRICKS"
    }
  }
}

variables {
  subscription_id = "00000000-0000-0000-0000-000000000000"
}

run "plans" {
  command = plan

  assert {
    condition     = module.databricks.name == "EXAMPLE-LAB-DATABRICKS"
    error_message = "The workspace name should derive from name_prefix."
  }

  assert {
    condition     = length(azurerm_subnet_network_security_group_association.databricks) == 2
    error_message = "Both cluster subnets need the security group before the workspace is created."
  }

  assert {
    condition     = keys(module.databricks.private_ip_addresses) == ["browser_authentication", "ui_api"]
    error_message = "A private workspace needs the ui_api and browser_authentication endpoints."
  }
}
