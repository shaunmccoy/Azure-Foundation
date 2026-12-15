# Offline tests: no Azure credentials needed. Run with `terraform test`.
mock_provider "azurerm" {
  mock_resource "azurerm_application_insights" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Insights/components/example-mlw-appinsights"
    }
  }

  mock_resource "azurerm_machine_learning_workspace" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.MachineLearningServices/workspaces/example-mlw"
    }
  }
}

variables {
  name                       = "example-mlw"
  resource_group_name        = "rg"
  location                   = "centralus"
  storage_account_id         = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Storage/storageAccounts/examplemlstorage"
  key_vault_id               = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.KeyVault/vaults/example-ml-kv"
  log_analytics_workspace_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.OperationalInsights/workspaces/logs"
}

run "private_workspace_with_managed_network" {
  command = plan

  assert {
    condition     = !azurerm_machine_learning_workspace.this.public_network_access_enabled
    error_message = "Public network access should be off by default."
  }

  assert {
    condition     = azurerm_machine_learning_workspace.this.storage_account_access_type == "Identity" && azurerm_machine_learning_workspace.this.identity[0].type == "SystemAssigned"
    error_message = "The workspace should reach storage with its identity, not account keys."
  }

  assert {
    condition     = azurerm_machine_learning_workspace.this.managed_network[0].isolation_mode == "AllowInternetOutbound" && !azurerm_machine_learning_workspace.this.v1_legacy_mode_enabled
    error_message = "Compute should run in the managed network, and the v1 API mode should be off."
  }

  assert {
    condition     = azurerm_application_insights.this.workspace_id == var.log_analytics_workspace_id
    error_message = "Application Insights should be workspace-based."
  }

  assert {
    condition     = length(azurerm_private_endpoint.this) == 0
    error_message = "No private endpoint unless asked for."
  }
}

run "approved_outbound_with_private_endpoint" {
  command = plan

  variables {
    container_registry_id          = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.ContainerRegistry/registries/examplemlregistry"
    identity_ids                   = ["/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.ManagedIdentity/userAssignedIdentities/ml"]
    managed_network_isolation_mode = "AllowOnlyApprovedOutbound"

    private_endpoint = {
      subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/vnet/subnets/PrivateEndpoints"
      private_dns_zone_ids = [
        "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Network/privateDnsZones/privatelink.api.azureml.ms",
        "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Network/privateDnsZones/privatelink.notebooks.azure.net",
      ]
    }

    outbound_private_endpoints = {
      lake = {
        service_resource_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Storage/storageAccounts/examplelake"
        sub_resource_target = "dfs"
      }
    }

    outbound_fqdns = {
      packages = "packages.example.com"
    }
  }

  assert {
    condition     = azurerm_machine_learning_workspace.this.managed_network[0].isolation_mode == "AllowOnlyApprovedOutbound" && azurerm_machine_learning_workspace.this.identity[0].type == "SystemAssigned, UserAssigned"
    error_message = "Isolation mode and user-assigned identities should reach the workspace."
  }

  assert {
    condition     = azurerm_private_endpoint.this[0].private_service_connection[0].subresource_names == tolist(["amlworkspace"]) && length(azurerm_private_endpoint.this[0].private_dns_zone_group[0].private_dns_zone_ids) == 2
    error_message = "The private endpoint should target amlworkspace and register in both zones."
  }

  assert {
    condition     = azurerm_machine_learning_workspace_network_outbound_rule_fqdn.this["packages"].destination_fqdn == "packages.example.com" && azurerm_machine_learning_workspace_network_outbound_rule_private_endpoint.this["lake"].sub_resource_target == "dfs"
    error_message = "Outbound rules should be created from the maps."
  }
}

run "rejects_fqdn_rules_with_internet_outbound" {
  command = plan

  variables {
    outbound_fqdns = {
      packages = "packages.example.com"
    }
  }

  expect_failures = [var.outbound_fqdns]
}

run "rejects_outbound_endpoints_without_managed_network" {
  command = plan

  variables {
    managed_network_isolation_mode = "Disabled"

    outbound_private_endpoints = {
      lake = {
        service_resource_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Storage/storageAccounts/examplelake"
        sub_resource_target = "dfs"
      }
    }
  }

  expect_failures = [var.outbound_private_endpoints]
}

run "rejects_unknown_isolation_mode" {
  command = plan

  variables {
    managed_network_isolation_mode = "Open"
  }

  expect_failures = [var.managed_network_isolation_mode]
}
