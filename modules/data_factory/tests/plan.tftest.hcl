# Offline tests: no Azure credentials needed. Run with `terraform test`.
mock_provider "azurerm" {
  mock_resource "azurerm_data_factory" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.DataFactory/factories/example-adf"
    }
  }
}

variables {
  name                       = "example-adf"
  resource_group_name        = "rg"
  location                   = "centralus"
  log_analytics_workspace_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.OperationalInsights/workspaces/logs"
}

run "private_factory_with_managed_network" {
  command = plan

  assert {
    condition     = !azurerm_data_factory.this.public_network_enabled && azurerm_data_factory.this.managed_virtual_network_enabled
    error_message = "The factory should be private with a managed virtual network by default."
  }

  assert {
    condition     = azurerm_data_factory.this.identity[0].type == "SystemAssigned"
    error_message = "The factory should have a system-assigned identity."
  }

  assert {
    condition     = azurerm_data_factory_integration_runtime_azure.managed[0].virtual_network_enabled && azurerm_data_factory_integration_runtime_azure.managed[0].name == "AutoResolveIntegrationRuntime"
    error_message = "The AutoResolve integration runtime should run in the managed virtual network."
  }

  assert {
    condition     = length(azurerm_data_factory.this.vsts_configuration) == 0 && length(azurerm_data_factory.this.github_configuration) == 0
    error_message = "No Git integration unless asked for."
  }

  assert {
    condition     = azurerm_monitor_diagnostic_setting.this.log_analytics_destination_type == "Dedicated"
    error_message = "Diagnostics should use resource-specific tables."
  }
}

run "git_endpoints_and_managed_private_endpoints" {
  command = plan

  variables {
    identity_ids = ["/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.ManagedIdentity/userAssignedIdentities/adf"]

    azure_devops_repo = {
      account_name    = "example-org"
      project_name    = "data"
      repository_name = "pipelines"
      tenant_id       = "00000000-0000-0000-0000-000000000002"
    }

    global_parameters = {
      environment = { type = "String", value = "dev" }
      retries     = { type = "Int", value = "3" }
    }

    managed_private_endpoints = {
      lake = { target_resource_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Storage/storageAccounts/examplelake", subresource_name = "dfs" }
    }

    private_endpoints = {
      dataFactory = { subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/vnet/subnets/PrivateEndpoints" }
      portal = {
        subnet_id            = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/vnet/subnets/PrivateEndpoints"
        private_dns_zone_ids = ["/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Network/privateDnsZones/privatelink.adf.azure.com"]
      }
    }
  }

  assert {
    condition     = azurerm_data_factory.this.vsts_configuration[0].branch_name == "main" && azurerm_data_factory.this.vsts_configuration[0].root_folder == "/"
    error_message = "Azure Repos integration should default to the main branch and the root folder."
  }

  assert {
    condition     = azurerm_data_factory.this.identity[0].type == "SystemAssigned, UserAssigned" && length(azurerm_data_factory.this.global_parameter) == 2
    error_message = "User-assigned identities and global parameters should reach the factory."
  }

  assert {
    condition     = azurerm_private_endpoint.this["dataFactory"].private_service_connection[0].subresource_names == tolist(["dataFactory"]) && azurerm_private_endpoint.this["portal"].name == "PRIVATELINK-PORTAL-EXAMPLE-ADF"
    error_message = "One private endpoint per sub-resource."
  }

  assert {
    condition     = azurerm_data_factory_managed_private_endpoint.this["lake"].subresource_name == "dfs"
    error_message = "Managed private endpoints should be created from the map."
  }
}

run "no_managed_network" {
  command = plan

  variables {
    managed_virtual_network_enabled = false
  }

  assert {
    condition     = length(azurerm_data_factory_integration_runtime_azure.managed) == 0
    error_message = "No managed integration runtime without a managed virtual network."
  }
}

run "rejects_two_git_providers" {
  command = plan

  variables {
    azure_devops_repo = {
      account_name    = "example-org"
      project_name    = "data"
      repository_name = "pipelines"
      tenant_id       = "00000000-0000-0000-0000-000000000002"
    }
    github_repo = {
      account_name    = "example-org"
      repository_name = "pipelines"
    }
  }

  expect_failures = [var.azure_devops_repo]
}

run "rejects_managed_private_endpoint_without_managed_network" {
  command = plan

  variables {
    managed_virtual_network_enabled = false
    managed_private_endpoints = {
      lake = { target_resource_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Storage/storageAccounts/examplelake", subresource_name = "dfs" }
    }
  }

  expect_failures = [var.managed_private_endpoints]
}

run "rejects_unknown_private_endpoint_sub_resource" {
  command = plan

  variables {
    private_endpoints = {
      blob = { subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/vnet/subnets/PrivateEndpoints" }
    }
  }

  expect_failures = [var.private_endpoints]
}
