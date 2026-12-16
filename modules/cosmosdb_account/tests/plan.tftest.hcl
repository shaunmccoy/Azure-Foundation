# Offline tests: no Azure credentials needed. Run with `terraform test`.
mock_provider "azurerm" {
  mock_resource "azurerm_cosmosdb_account" {
    # Known at plan time so the runs can assert on scopes built from the account ID.
    override_during = plan

    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.DocumentDB/databaseAccounts/example-cosmos"
    }
  }
}

variables {
  name                       = "example-cosmos"
  resource_group_name        = "rg"
  location                   = "centralus"
  log_analytics_workspace_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.OperationalInsights/workspaces/logs"
}

run "secure_defaults" {
  command = plan

  assert {
    condition     = !azurerm_cosmosdb_account.this.public_network_access_enabled && !azurerm_cosmosdb_account.this.local_authentication_enabled
    error_message = "Public network access and key authentication should be off by default."
  }

  assert {
    condition     = azurerm_cosmosdb_account.this.minimal_tls_version == "Tls12" && !azurerm_cosmosdb_account.this.access_key_metadata_writes_enabled
    error_message = "TLS 1.2 is the minimum and keys must not be able to change account settings."
  }

  assert {
    condition     = alltrue([for g in azurerm_cosmosdb_account.this.geo_location : g.zone_redundant])
    error_message = "Replicas should be zone redundant by default."
  }

  assert {
    condition     = azurerm_cosmosdb_account.this.backup[0].type == "Continuous" && azurerm_cosmosdb_account.this.consistency_policy[0].consistency_level == "Session"
    error_message = "Defaults should be continuous backup and Session consistency."
  }

  assert {
    condition     = length(azurerm_private_endpoint.this) == 0 && length(azurerm_cosmosdb_sql_database.this) == 0
    error_message = "No private endpoint or database is created unless asked for."
  }
}

run "multi_region_with_databases_and_private_endpoint" {
  command = plan

  variables {
    failover_locations = [{ location = "eastus2" }, { location = "westus3", zone_redundant = false }]

    private_endpoint = {
      subnet_id            = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/vnet/subnets/PrivateEndpoints"
      private_dns_zone_ids = ["/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Network/privateDnsZones/privatelink.documents.azure.com"]
    }

    sql_databases = {
      orders = {
        autoscale_max_throughput = 4000
        containers = {
          items  = { partition_key_paths = ["/customerId"] }
          events = { partition_key_paths = ["/tenantId", "/id"], partition_key_kind = "MultiHash", default_ttl = 86400 }
        }
      }
      catalog = {
        containers = {
          products = { partition_key_paths = ["/sku"], throughput = 400, unique_keys = [["/sku", "/region"]] }
        }
      }
    }

    sql_role_assignments = {
      app = { principal_id = "00000000-0000-0000-0000-000000000011", database = "orders" }
      ops = { principal_id = "00000000-0000-0000-0000-000000000012", role = "Reader" }
    }
  }

  assert {
    condition     = { for g in azurerm_cosmosdb_account.this.geo_location : g.location => g.failover_priority } == { centralus = 0, eastus2 = 1, westus3 = 2 }
    error_message = "Failover priority should follow the order of failover_locations."
  }

  assert {
    condition     = toset(keys(azurerm_cosmosdb_sql_container.this)) == toset(["orders/items", "orders/events", "catalog/products"])
    error_message = "Containers should be keyed database/container."
  }

  assert {
    condition     = azurerm_cosmosdb_sql_database.this["orders"].autoscale_settings[0].max_throughput == 4000 && azurerm_cosmosdb_sql_container.this["catalog/products"].throughput == 400
    error_message = "Throughput settings should reach the database and the container."
  }

  assert {
    condition     = azurerm_private_endpoint.this[0].private_service_connection[0].subresource_names == tolist(["Sql"])
    error_message = "A NoSQL account's private endpoint should target the Sql sub-resource."
  }

  assert {
    condition     = endswith(azurerm_cosmosdb_sql_role_assignment.this["app"].scope, "/dbs/orders") && endswith(azurerm_cosmosdb_sql_role_assignment.this["ops"].role_definition_id, "000000000001")
    error_message = "Role assignments should resolve the database scope and the built-in role."
  }
}

run "firewall_rules_open_public_access" {
  command = plan

  variables {
    ip_range_filter = ["192.0.2.0/24"]
  }

  assert {
    condition     = azurerm_cosmosdb_account.this.public_network_access_enabled
    error_message = "An IP rule needs public network access."
  }
}

run "rejects_strong_consistency_with_multi_write" {
  command = plan

  variables {
    multiple_write_locations_enabled = true
    consistency_policy               = { level = "Strong" }
  }

  expect_failures = [var.multiple_write_locations_enabled]
}

run "rejects_tight_staleness_on_multi_region" {
  command = plan

  variables {
    failover_locations = [{ location = "eastus2" }]
    consistency_policy = { level = "BoundedStaleness", max_interval_in_seconds = 5, max_staleness_prefix = 100 }
  }

  expect_failures = [var.consistency_policy]
}

run "rejects_manual_and_autoscale_together" {
  command = plan

  variables {
    sql_databases = {
      orders = { throughput = 400, autoscale_max_throughput = 4000 }
    }
  }

  expect_failures = [var.sql_databases]
}

run "rejects_unknown_role" {
  command = plan

  variables {
    sql_role_assignments = {
      app = { principal_id = "00000000-0000-0000-0000-000000000011", role = "Owner" }
    }
  }

  expect_failures = [var.sql_role_assignments]
}
