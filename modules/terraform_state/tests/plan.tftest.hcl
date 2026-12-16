# Offline tests: no Azure credentials needed. Run with `terraform test`.
mock_provider "azurerm" {
  mock_resource "azurerm_storage_account" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Storage/storageAccounts/orgptfstate01"
    }
  }

  mock_resource "azurerm_storage_container" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Storage/storageAccounts/orgptfstate01/blobServices/default/containers/tfstate"
    }
  }
}

variables {
  name                       = "orgptfstate01"
  resource_group_name        = "rg"
  location                   = "centralus"
  log_analytics_workspace_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.OperationalInsights/workspaces/logs"

  contributor_principal_ids = {
    pipeline = "00000000-0000-0000-0000-0000000000aa"
  }
}

run "locked_down_by_default" {
  command = plan

  assert {
    condition     = output.backend_config.use_azuread_auth == true && output.backend_config.container_name == "tfstate"
    error_message = "State should be accessed with Entra ID in the tfstate container."
  }

  assert {
    condition     = length(azurerm_management_lock.this) == 1 && length(azurerm_role_assignment.contributor) == 1
    error_message = "Expected a delete lock and one role assignment."
  }
}

run "with_private_endpoint" {
  command = plan

  variables {
    private_endpoint = {
      subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/vnet/subnets/PrivateLink"
    }
  }

  assert {
    condition     = length(module.storage_account.private_ip_addresses) == 1
    error_message = "The blob private endpoint should be created."
  }
}
