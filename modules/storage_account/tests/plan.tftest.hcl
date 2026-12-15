# Offline tests: no Azure credentials needed. Run with `terraform test`.
mock_provider "azurerm" {
  mock_resource "azurerm_storage_account" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Storage/storageAccounts/orgexample01"
    }
  }
}

variables {
  name                       = "orgexample01"
  resource_group_name        = "rg"
  location                   = "centralus"
  log_analytics_workspace_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.OperationalInsights/workspaces/logs"
}

run "secure_defaults" {
  command = plan

  assert {
    condition     = azurerm_storage_account.this.shared_access_key_enabled == false && azurerm_storage_account.this.allow_nested_items_to_be_public == false
    error_message = "Shared keys and public blobs must be off by default."
  }

  assert {
    condition     = azurerm_storage_account.this.min_tls_version == "TLS1_2" && azurerm_storage_account.this.public_network_access == "Disabled"
    error_message = "TLS 1.2 and no public network access by default."
  }
}

run "data_lake_with_containers_and_private_endpoints" {
  command = plan

  variables {
    hierarchical_namespace_enabled = true
    blob_versioning_enabled        = true
    containers                     = ["raw", "curated"]
    private_endpoints = {
      blob = { subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/vnet/subnets/PrivateLink" }
      dfs  = { subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/vnet/subnets/PrivateLink" }
    }
  }

  assert {
    condition     = azurerm_storage_account.this.is_hns_enabled == true && length(azurerm_storage_container.this) == 2 && length(azurerm_private_endpoint.this) == 2
    error_message = "Expected a Data Lake account with two file systems and two private endpoints."
  }

  assert {
    condition     = azurerm_storage_account.this.blob_properties[0].versioning_enabled == false
    error_message = "Versioning must stay off on hierarchical-namespace accounts."
  }
}

run "rejects_invalid_name" {
  command = plan

  variables {
    name = "Not-A-Valid-Name"
  }

  expect_failures = [var.name]
}
