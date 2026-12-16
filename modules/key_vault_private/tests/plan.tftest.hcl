# Offline tests: no Azure credentials needed. Run with `terraform test`.
mock_provider "azurerm" {
  mock_resource "azurerm_key_vault" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.KeyVault/vaults/example-kv"
    }
  }
}

variables {
  name                       = "example-kv"
  resource_group_name        = "rg"
  location                   = "centralus"
  tenant_id                  = "00000000-0000-0000-0000-000000000000"
  private_endpoint_subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/vnet/subnets/PrivateLink"
  log_analytics_workspace_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.OperationalInsights/workspaces/logs"

  role_assignments = {
    app = {
      principal_id         = "00000000-0000-0000-0000-0000000000aa"
      role_definition_name = "Key Vault Secrets User"
    }
  }
}

run "private_rbac_vault" {
  command = plan

  assert {
    condition     = azurerm_key_vault.this.rbac_authorization_enabled == true && azurerm_key_vault.this.purge_protection_enabled == true
    error_message = "The vault must use Azure RBAC with purge protection."
  }

  assert {
    condition     = azurerm_key_vault.this.public_network_access_enabled == false && azurerm_key_vault.this.network_acls[0].default_action == "Deny"
    error_message = "The vault must not be reachable from public networks."
  }

  assert {
    condition     = length(azurerm_role_assignment.this) == 1
    error_message = "One role assignment per entry."
  }
}

run "rejects_invalid_name" {
  command = plan

  variables {
    name = "this-name-is-far-too-long-for-a-key-vault"
  }

  expect_failures = [var.name]
}
