# Offline tests: no Azure credentials needed. Run with `terraform test`.
mock_provider "azurerm" {
  mock_resource "azurerm_mssql_server" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Sql/servers/example-sql"
    }
  }

  mock_resource "azurerm_mssql_database" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Sql/servers/example-sql/databases/app"
    }
  }
}

mock_provider "random" {}

variables {
  name                       = "example-sql"
  resource_group_name        = "rg"
  location                   = "centralus"
  log_analytics_workspace_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.OperationalInsights/workspaces/logs"

  entra_administrator = {
    login_username = "sql-admins"
    object_id      = "00000000-0000-0000-0000-000000000011"
  }
}

run "entra_only_private_server" {
  command = plan

  assert {
    condition     = azurerm_mssql_server.this.azuread_administrator[0].azuread_authentication_only
    error_message = "Entra ID-only authentication should be the default."
  }

  assert {
    condition     = azurerm_mssql_server.this.administrator_login_password == null && length(random_password.sql_administrator) == 0 && length(azurerm_key_vault_secret.sql_administrator) == 0
    error_message = "No SQL login or password should exist on an Entra ID-only server."
  }

  assert {
    condition     = !azurerm_mssql_server.this.public_network_access_enabled && azurerm_mssql_server.this.minimum_tls_version == "1.2"
    error_message = "Public network access should be off and TLS 1.2 the minimum."
  }

  assert {
    condition     = azurerm_mssql_server_extended_auditing_policy.this.log_monitoring_enabled && azurerm_mssql_server_extended_auditing_policy.this.storage_account_access_key == null
    error_message = "Auditing should go to Azure Monitor, without a storage key."
  }

  assert {
    condition     = toset([for l in azurerm_monitor_diagnostic_setting.audit.enabled_log : l.category]) == toset(["SQLSecurityAuditEvents", "DevOpsOperationsAudit"])
    error_message = "The master database setting should carry both audit categories."
  }

  assert {
    condition     = length(azurerm_mssql_server_security_alert_policy.this) == 1
    error_message = "Defender for SQL should be on by default."
  }
}

run "databases_with_private_endpoint" {
  command = plan

  variables {
    private_endpoint = {
      subnet_id            = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/vnet/subnets/PrivateEndpoints"
      private_dns_zone_ids = ["/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Network/privateDnsZones/privatelink.database.windows.net"]
    }

    databases = {
      app = {
        sku_name                    = "GP_S_Gen5_2"
        min_capacity                = 0.5
        auto_pause_delay_in_minutes = 60
      }
      reporting = { sku_name = "S0", short_term_retention_days = 14 }
      critical  = { sku_name = "BC_Gen5_4", zone_redundant = false, long_term_retention = { weekly_retention = "P4W" } }
    }
  }

  assert {
    condition     = azurerm_mssql_database.this["app"].zone_redundant && !azurerm_mssql_database.this["reporting"].zone_redundant && !azurerm_mssql_database.this["critical"].zone_redundant
    error_message = "Zone redundancy should default on for capable SKUs, off for DTU SKUs, and follow an explicit setting."
  }

  assert {
    condition     = azurerm_mssql_database.this["reporting"].short_term_retention_policy[0].retention_days == 14 && azurerm_mssql_database.this["critical"].long_term_retention_policy[0].weekly_retention == "P4W"
    error_message = "Backup retention should follow the inputs."
  }

  assert {
    condition     = length(azurerm_monitor_diagnostic_setting.database) == 3 && alltrue([for l in azurerm_monitor_diagnostic_setting.database["app"].enabled_log : l.category != "SQLSecurityAuditEvents"])
    error_message = "Each database should get diagnostics, without duplicating audit events."
  }

  assert {
    condition     = azurerm_private_endpoint.this[0].private_service_connection[0].subresource_names == tolist(["sqlServer"])
    error_message = "The private endpoint should target the sqlServer sub-resource."
  }
}

run "sql_login_password_goes_to_key_vault" {
  command = plan

  variables {
    entra_authentication_only = false

    sql_administrator = {
      login        = "sqladmin"
      key_vault_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.KeyVault/vaults/example-kv"
    }
  }

  assert {
    condition     = azurerm_mssql_server.this.administrator_login == "sqladmin" && !azurerm_mssql_server.this.azuread_administrator[0].azuread_authentication_only
    error_message = "The SQL login should be set when Entra ID-only authentication is turned off."
  }

  assert {
    condition     = random_password.sql_administrator[0].length == 32 && azurerm_key_vault_secret.sql_administrator[0].name == "example-sql-sql-admin-password"
    error_message = "The password should be generated and stored in the caller's Key Vault."
  }
}

run "firewall_rules_open_public_access" {
  command = plan

  variables {
    firewall_rules = {
      office = { start_ip_address = "192.0.2.10", end_ip_address = "192.0.2.20" }
    }
    virtual_network_subnet_ids = {
      app = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/vnet/subnets/App"
    }
  }

  assert {
    condition     = azurerm_mssql_server.this.public_network_access_enabled && length(azurerm_mssql_firewall_rule.this) == 1 && length(azurerm_mssql_virtual_network_rule.this) == 1
    error_message = "Firewall and VNet rules need public network access."
  }
}

run "rejects_sql_login_on_entra_only_server" {
  command = plan

  variables {
    sql_administrator = {
      login        = "sqladmin"
      key_vault_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.KeyVault/vaults/example-kv"
    }
  }

  expect_failures = [var.sql_administrator]
}

run "rejects_mixed_authentication_without_sql_login" {
  command = plan

  variables {
    entra_authentication_only = false
  }

  expect_failures = [var.sql_administrator]
}

run "rejects_dedicated_sql_pool_sku" {
  command = plan

  variables {
    databases = {
      warehouse = { sku_name = "DW100c" }
    }
  }

  expect_failures = [var.databases]
}

run "rejects_elastic_pool_sku_without_pool" {
  command = plan

  variables {
    databases = {
      pooled = { sku_name = "ElasticPool" }
    }
  }

  expect_failures = [var.databases]
}
