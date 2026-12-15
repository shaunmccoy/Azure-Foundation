# Offline tests: no Azure credentials needed. Run with `terraform test`.
mock_provider "azurerm" {
  mock_resource "azurerm_databricks_workspace" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Databricks/workspaces/example-dbw"
    }
  }

  mock_resource "azurerm_databricks_access_connector" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Databricks/accessConnectors/example-dbw-access-connector"
    }
  }
}

variables {
  name                       = "example-dbw"
  resource_group_name        = "rg"
  location                   = "centralus"
  log_analytics_workspace_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.OperationalInsights/workspaces/logs"

  virtual_network_id  = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/vnet"
  public_subnet_name  = "databricks-host"
  private_subnet_name = "databricks-container"

  public_subnet_network_security_group_association_id  = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/vnet/subnets/databricks-host"
  private_subnet_network_security_group_association_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/vnet/subnets/databricks-container"
}

run "private_vnet_injected_workspace" {
  command = plan

  assert {
    condition     = azurerm_databricks_workspace.this.sku == "premium" && !azurerm_databricks_workspace.this.public_network_access_enabled
    error_message = "The workspace should be premium and closed to the internet by default."
  }

  assert {
    condition     = azurerm_databricks_workspace.this.network_security_group_rules_required == "NoAzureDatabricksRules"
    error_message = "A private workspace must not need control-plane NSG rules."
  }

  assert {
    condition     = azurerm_databricks_workspace.this.custom_parameters[0].no_public_ip && azurerm_databricks_workspace.this.custom_parameters[0].private_subnet_name == "databricks-container"
    error_message = "Clusters should be injected into the caller's subnets without public IPs."
  }

  assert {
    condition     = length(azurerm_monitor_diagnostic_setting.this) == 1 && length(azurerm_databricks_access_connector.this) == 0
    error_message = "Diagnostics are on; no access connector unless the storage firewall is enabled."
  }
}

run "private_link_and_storage_firewall" {
  command = plan

  variables {
    default_storage_firewall_enabled  = true
    infrastructure_encryption_enabled = true

    private_endpoints = {
      backend = {
        subnet_id            = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/vnet/subnets/PrivateEndpoints"
        private_dns_zone_ids = ["/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Network/privateDnsZones/privatelink.azuredatabricks.net"]
      }
      auth = {
        subnet_id        = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/transit/subnets/PrivateEndpoints"
        subresource_name = "browser_authentication"
      }
    }
  }

  assert {
    condition     = azurerm_private_endpoint.this["backend"].private_service_connection[0].subresource_names == tolist(["databricks_ui_api"]) && azurerm_private_endpoint.this["auth"].private_service_connection[0].subresource_names == tolist(["browser_authentication"])
    error_message = "Private endpoints should target the requested sub-resources."
  }

  assert {
    condition     = length(azurerm_databricks_access_connector.this) == 1 && azurerm_databricks_workspace.this.default_storage_firewall_enabled
    error_message = "The storage firewall needs an access connector."
  }
}

run "public_standard_workspace" {
  command = plan

  variables {
    sku                           = "standard"
    public_network_access_enabled = true
  }

  assert {
    condition     = azurerm_databricks_workspace.this.network_security_group_rules_required == "AllRules" && length(azurerm_monitor_diagnostic_setting.this) == 0
    error_message = "A public standard workspace needs all NSG rules and has no diagnostic logs."
  }
}

run "rejects_private_standard_workspace" {
  command = plan

  variables {
    sku = "standard"
  }

  expect_failures = [var.sku]
}

run "rejects_control_plane_rules_on_private_workspace" {
  command = plan

  variables {
    network_security_group_rules_required = "AllRules"
  }

  expect_failures = [var.network_security_group_rules_required]
}

run "rejects_unknown_private_endpoint_sub_resource" {
  command = plan

  variables {
    private_endpoints = {
      storage = {
        subnet_id        = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/vnet/subnets/PrivateEndpoints"
        subresource_name = "blob"
      }
    }
  }

  expect_failures = [var.private_endpoints]
}
