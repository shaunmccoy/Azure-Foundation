locals {
  firewall_open = length(var.ip_range_filter) > 0 || length(var.virtual_network_subnet_ids) > 0

  sql_containers = merge([
    for db_name, db in var.sql_databases : {
      for container_name, container in db.containers :
      "${db_name}/${container_name}" => merge(container, { database_name = db_name, name = container_name })
    }
  ]...)

  # Built-in data-plane role definitions, the same in every account.
  sql_role_definition_ids = {
    Reader      = "${azurerm_cosmosdb_account.this.id}/sqlRoleDefinitions/00000000-0000-0000-0000-000000000001"
    Contributor = "${azurerm_cosmosdb_account.this.id}/sqlRoleDefinitions/00000000-0000-0000-0000-000000000002"
  }
}

resource "azurerm_cosmosdb_account" "this" {
  name                = var.name
  resource_group_name = var.resource_group_name
  location            = var.location
  offer_type          = "Standard"
  kind                = var.kind
  free_tier_enabled   = var.free_tier_enabled
  tags                = var.tags

  automatic_failover_enabled       = var.automatic_failover_enabled
  multiple_write_locations_enabled = var.multiple_write_locations_enabled

  # Entra ID on the data plane; keys, when enabled at all, cannot change account settings.
  local_authentication_enabled       = var.local_authentication_enabled
  access_key_metadata_writes_enabled = false
  minimal_tls_version                = "Tls12"

  public_network_access_enabled         = local.firewall_open
  ip_range_filter                       = var.ip_range_filter
  is_virtual_network_filter_enabled     = length(var.virtual_network_subnet_ids) > 0
  network_acl_bypass_for_azure_services = var.network_acl_bypass_for_azure_services

  consistency_policy {
    consistency_level       = var.consistency_policy.level
    max_interval_in_seconds = var.consistency_policy.level == "BoundedStaleness" ? var.consistency_policy.max_interval_in_seconds : null
    max_staleness_prefix    = var.consistency_policy.level == "BoundedStaleness" ? var.consistency_policy.max_staleness_prefix : null
  }

  geo_location {
    location          = var.location
    failover_priority = 0
    zone_redundant    = var.zone_redundant
  }

  dynamic "geo_location" {
    for_each = var.failover_locations

    content {
      location          = geo_location.value.location
      failover_priority = geo_location.key + 1
      zone_redundant    = geo_location.value.zone_redundant
    }
  }

  dynamic "capabilities" {
    for_each = toset(var.capabilities)

    content {
      name = capabilities.value
    }
  }

  dynamic "capacity" {
    for_each = var.total_throughput_limit == null ? [] : [var.total_throughput_limit]

    content {
      total_throughput_limit = capacity.value
    }
  }

  dynamic "virtual_network_rule" {
    for_each = var.virtual_network_subnet_ids

    content {
      id = virtual_network_rule.value
    }
  }

  backup {
    type                = var.backup.type
    tier                = var.backup.type == "Continuous" ? var.backup.tier : null
    interval_in_minutes = var.backup.type == "Periodic" ? var.backup.interval_in_minutes : null
    retention_in_hours  = var.backup.type == "Periodic" ? var.backup.retention_in_hours : null
    storage_redundancy  = var.backup.type == "Periodic" ? var.backup.storage_redundancy : null
  }

  identity {
    type = "SystemAssigned"
  }
}

resource "azurerm_cosmosdb_sql_database" "this" {
  for_each = var.sql_databases

  name                = each.key
  resource_group_name = var.resource_group_name
  account_name        = azurerm_cosmosdb_account.this.name
  throughput          = each.value.throughput

  dynamic "autoscale_settings" {
    for_each = each.value.autoscale_max_throughput == null ? [] : [each.value.autoscale_max_throughput]

    content {
      max_throughput = autoscale_settings.value
    }
  }
}

resource "azurerm_cosmosdb_sql_container" "this" {
  for_each = local.sql_containers

  name                = each.value.name
  resource_group_name = var.resource_group_name
  account_name        = azurerm_cosmosdb_account.this.name
  database_name       = azurerm_cosmosdb_sql_database.this[each.value.database_name].name
  partition_key_paths = each.value.partition_key_paths
  partition_key_kind  = each.value.partition_key_kind
  throughput          = each.value.throughput
  default_ttl         = each.value.default_ttl

  dynamic "autoscale_settings" {
    for_each = each.value.autoscale_max_throughput == null ? [] : [each.value.autoscale_max_throughput]

    content {
      max_throughput = autoscale_settings.value
    }
  }

  indexing_policy {
    indexing_mode = "consistent"

    dynamic "included_path" {
      for_each = each.value.included_paths

      content {
        path = included_path.value
      }
    }

    dynamic "excluded_path" {
      for_each = each.value.excluded_paths

      content {
        path = excluded_path.value
      }
    }
  }

  dynamic "unique_key" {
    for_each = each.value.unique_keys

    content {
      paths = unique_key.value
    }
  }
}

resource "azurerm_cosmosdb_sql_role_assignment" "this" {
  for_each = var.sql_role_assignments

  resource_group_name = var.resource_group_name
  account_name        = azurerm_cosmosdb_account.this.name
  role_definition_id  = local.sql_role_definition_ids[each.value.role]
  principal_id        = each.value.principal_id
  scope               = each.value.database == null ? azurerm_cosmosdb_account.this.id : "${azurerm_cosmosdb_account.this.id}/dbs/${each.value.database}"

  # A database-scoped grant is rejected until the database exists.
  depends_on = [azurerm_cosmosdb_sql_database.this]
}

resource "azurerm_private_endpoint" "this" {
  count = var.private_endpoint == null ? 0 : 1

  name                = "PRIVATELINK-COSMOS-${upper(var.name)}"
  location            = var.location
  resource_group_name = coalesce(var.private_endpoint_resource_group_name, var.resource_group_name)
  subnet_id           = var.private_endpoint.subnet_id
  tags                = var.tags

  private_service_connection {
    name                           = var.name
    private_connection_resource_id = azurerm_cosmosdb_account.this.id
    is_manual_connection           = false
    subresource_names              = [coalesce(var.private_endpoint.subresource_name, var.kind == "MongoDB" ? "MongoDB" : "Sql")]
  }

  # Registers the global and per-region records in the central zone.
  dynamic "private_dns_zone_group" {
    for_each = length(var.private_endpoint.private_dns_zone_ids) == 0 ? [] : [var.private_endpoint.private_dns_zone_ids]

    content {
      name                 = "default"
      private_dns_zone_ids = private_dns_zone_group.value
    }
  }
}

resource "azurerm_monitor_diagnostic_setting" "this" {
  name                       = "LOGANALYTICS-DIAGNOSTICS"
  target_resource_id         = azurerm_cosmosdb_account.this.id
  log_analytics_workspace_id = var.log_analytics_workspace_id

  # Resource-specific tables (CDBDataPlaneRequests, ...) instead of AzureDiagnostics.
  log_analytics_destination_type = "Dedicated"

  enabled_log {
    category_group = "allLogs"
  }

  # Cosmos DB has no AllMetrics category; Requests is its only platform metric category.
  enabled_metric {
    category = "Requests"
  }
}
