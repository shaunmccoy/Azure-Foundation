# Offline tests: no Azure credentials needed. Run with `terraform test`.
mock_provider "azurerm" {
  mock_resource "azurerm_storage_data_lake_gen2_filesystem" {
    defaults = {
      id = "https://examplelake.dfs.core.windows.net/synapse"
    }
  }

  mock_resource "azurerm_synapse_workspace" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Synapse/workspaces/examplesynapse"
    }
  }

  mock_resource "azurerm_synapse_sql_pool" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Synapse/workspaces/examplesynapse/sqlPools/warehouse"
    }
  }
}

mock_provider "random" {}

variables {
  name                       = "examplesynapse"
  resource_group_name        = "rg"
  location                   = "centralus"
  storage_account_id         = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Storage/storageAccounts/examplelake"
  log_analytics_workspace_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.OperationalInsights/workspaces/logs"

  entra_administrator = {
    login     = "synapse-admins"
    object_id = "00000000-0000-0000-0000-000000000011"
    tenant_id = "00000000-0000-0000-0000-000000000002"
  }
}

run "entra_only_private_workspace" {
  command = plan

  assert {
    condition     = azurerm_synapse_workspace.this.azuread_authentication_only && azurerm_synapse_workspace.this.sql_administrator_login == null && azurerm_synapse_workspace.this.sql_administrator_login_password == null
    error_message = "Entra ID-only authentication, with no SQL login or password, should be the default."
  }

  assert {
    condition     = length(random_password.sql_administrator) == 0 && length(azurerm_key_vault_secret.sql_administrator) == 0
    error_message = "No password should be generated on an Entra ID-only workspace."
  }

  assert {
    condition     = !azurerm_synapse_workspace.this.public_network_access_enabled && azurerm_synapse_workspace.this.managed_virtual_network_enabled && azurerm_synapse_workspace.this.data_exfiltration_protection_enabled
    error_message = "The workspace should be private, in a managed network, with exfiltration protection."
  }

  assert {
    condition     = azurerm_role_assignment.filesystem.role_definition_name == "Storage Blob Data Contributor" && endswith(azurerm_role_assignment.filesystem.scope, "/storageAccounts/examplelake/blobServices/default/containers/synapse")
    error_message = "The workspace identity should get data access on its own filesystem only."
  }

  assert {
    condition     = azurerm_synapse_workspace_extended_auditing_policy.this.log_monitoring_enabled && azurerm_synapse_workspace_extended_auditing_policy.this.storage_account_access_key == null
    error_message = "Auditing should go to Azure Monitor, without a storage key."
  }
}

run "sql_pools_endpoints_and_role_assignments" {
  command = plan

  variables {
    sql_pools = {
      warehouse = {}
      scratch   = { sku_name = "DW200c", storage_account_type = "LRS" }
    }

    private_endpoints = {
      Sql = { subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/vnet/subnets/PrivateEndpoints" }
      Dev = {
        subnet_id            = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/vnet/subnets/PrivateEndpoints"
        private_dns_zone_ids = ["/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Network/privateDnsZones/privatelink.dev.azuresynapse.net"]
      }
    }

    role_assignments = {
      engineers = { role_name = "Synapse Contributor", principal_id = "00000000-0000-0000-0000-000000000012" }
    }

    managed_private_endpoints = {
      lake = { target_resource_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Storage/storageAccounts/examplelake", subresource_name = "dfs" }
    }
  }

  assert {
    condition     = azurerm_synapse_sql_pool.this["warehouse"].sku_name == "DW100c" && azurerm_synapse_sql_pool.this["warehouse"].geo_backup_policy_enabled && !azurerm_synapse_sql_pool.this["scratch"].geo_backup_policy_enabled
    error_message = "Pools should default to DW100c with geo-backup, and drop geo-backup on LRS."
  }

  assert {
    condition     = alltrue([for p in azurerm_synapse_sql_pool.this : p.data_encrypted]) && length(azurerm_monitor_diagnostic_setting.sql_pool) == 2
    error_message = "Every pool should be encrypted and send diagnostics."
  }

  assert {
    condition     = azurerm_private_endpoint.this["Dev"].name == "PRIVATELINK-DEV-EXAMPLESYNAPSE" && length(azurerm_private_endpoint.this["Sql"].private_dns_zone_group) == 0
    error_message = "One private endpoint per sub-resource, with a DNS zone group only when zones are given."
  }

  assert {
    condition     = length(azurerm_synapse_role_assignment.this) == 1 && length(azurerm_synapse_managed_private_endpoint.this) == 1
    error_message = "Role assignments and managed private endpoints should be created."
  }
}

run "sql_login_password_goes_to_key_vault" {
  command = plan

  variables {
    entra_authentication_only = false

    sql_administrator = {
      login        = "sqladminuser"
      key_vault_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.KeyVault/vaults/example-kv"
      secret_name  = "synapse-sql-admin"
    }
  }

  assert {
    condition     = azurerm_synapse_workspace.this.sql_administrator_login == "sqladminuser" && !azurerm_synapse_workspace.this.azuread_authentication_only
    error_message = "The SQL login should be set when Entra ID-only authentication is turned off."
  }

  assert {
    condition     = random_password.sql_administrator[0].length == 32 && azurerm_key_vault_secret.sql_administrator[0].name == "synapse-sql-admin"
    error_message = "The password should be generated and stored in the caller's Key Vault."
  }
}

run "firewall_rules_open_public_access" {
  command = plan

  variables {
    firewall_rules = {
      office = { start_ip_address = "192.0.2.10", end_ip_address = "192.0.2.20" }
    }
  }

  assert {
    condition     = azurerm_synapse_workspace.this.public_network_access_enabled && length(azurerm_synapse_firewall_rule.this) == 1
    error_message = "Firewall rules need public network access."
  }
}

run "rejects_sql_login_on_entra_only_workspace" {
  command = plan

  variables {
    sql_administrator = {
      login        = "sqladminuser"
      key_vault_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.KeyVault/vaults/example-kv"
    }
  }

  expect_failures = [var.sql_administrator]
}

run "rejects_exfiltration_protection_without_managed_network" {
  command = plan

  variables {
    managed_virtual_network_enabled = false
  }

  expect_failures = [var.data_exfiltration_protection_enabled]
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
