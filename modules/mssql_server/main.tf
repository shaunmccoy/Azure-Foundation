locals {
  firewall_open = length(var.firewall_rules) > 0 || length(var.virtual_network_subnet_ids) > 0
}

# Only for servers that keep SQL logins. Lives in state and in the caller's Key Vault, never in code.
resource "random_password" "sql_administrator" {
  count = var.sql_administrator == null ? 0 : 1

  length      = 32
  min_lower   = 2
  min_upper   = 2
  min_numeric = 2
  min_special = 2
}

resource "azurerm_key_vault_secret" "sql_administrator" {
  count = var.sql_administrator == null ? 0 : 1

  name         = coalesce(var.sql_administrator.secret_name, "${var.name}-sql-admin-password")
  key_vault_id = var.sql_administrator.key_vault_id
  value        = random_password.sql_administrator[0].result
  content_type = "SQL login ${var.sql_administrator.login} on ${var.name}"
  tags         = var.tags
}

resource "azurerm_mssql_server" "this" {
  name                = var.name
  resource_group_name = var.resource_group_name
  location            = var.location
  version             = var.server_version
  connection_policy   = var.connection_policy
  minimum_tls_version = "1.2"
  tags                = var.tags

  administrator_login          = one(var.sql_administrator[*].login)
  administrator_login_password = one(random_password.sql_administrator[*].result)

  public_network_access_enabled        = local.firewall_open
  outbound_network_restriction_enabled = var.outbound_network_restriction_enabled

  azuread_administrator {
    login_username              = var.entra_administrator.login_username
    object_id                   = var.entra_administrator.object_id
    tenant_id                   = var.entra_administrator.tenant_id
    azuread_authentication_only = var.entra_authentication_only
  }

  identity {
    type = "SystemAssigned"
  }
}

resource "azurerm_mssql_firewall_rule" "this" {
  for_each = var.firewall_rules

  name             = each.key
  server_id        = azurerm_mssql_server.this.id
  start_ip_address = each.value.start_ip_address
  end_ip_address   = each.value.end_ip_address
}

resource "azurerm_mssql_virtual_network_rule" "this" {
  for_each = var.virtual_network_subnet_ids

  name      = each.key
  server_id = azurerm_mssql_server.this.id
  subnet_id = each.value
}

resource "azurerm_mssql_database" "this" {
  for_each = var.databases

  name                 = each.key
  server_id            = azurerm_mssql_server.this.id
  sku_name             = each.value.sku_name
  elastic_pool_id      = each.value.elastic_pool_id
  collation            = each.value.collation
  max_size_gb          = each.value.max_size_gb
  license_type         = each.value.license_type
  storage_account_type = each.value.storage_account_type
  tags                 = var.tags

  # A pooled database inherits zone redundancy from its pool.
  zone_redundant = each.value.zone_redundant != null ? each.value.zone_redundant : (
    each.value.sku_name == "ElasticPool" ? null : can(regex("^(P[0-9]+$|BC_|GP_(S_)?Gen5_)", each.value.sku_name))
  )

  min_capacity                = each.value.min_capacity
  auto_pause_delay_in_minutes = each.value.auto_pause_delay_in_minutes

  short_term_retention_policy {
    retention_days = each.value.short_term_retention_days
  }

  dynamic "long_term_retention_policy" {
    for_each = each.value.long_term_retention == null ? [] : [each.value.long_term_retention]

    content {
      weekly_retention  = long_term_retention_policy.value.weekly_retention
      monthly_retention = long_term_retention_policy.value.monthly_retention
      yearly_retention  = long_term_retention_policy.value.yearly_retention
      week_of_year      = long_term_retention_policy.value.week_of_year
    }
  }
}

resource "azurerm_private_endpoint" "this" {
  count = var.private_endpoint == null ? 0 : 1

  name                = "PRIVATELINK-SQL-${upper(var.name)}"
  location            = var.location
  resource_group_name = coalesce(var.private_endpoint_resource_group_name, var.resource_group_name)
  subnet_id           = var.private_endpoint.subnet_id
  tags                = var.tags

  private_service_connection {
    name                           = var.name
    private_connection_resource_id = azurerm_mssql_server.this.id
    is_manual_connection           = false
    subresource_names              = ["sqlServer"]
  }

  dynamic "private_dns_zone_group" {
    for_each = length(var.private_endpoint.private_dns_zone_ids) == 0 ? [] : [var.private_endpoint.private_dns_zone_ids]

    content {
      name                 = "default"
      private_dns_zone_ids = private_dns_zone_group.value
    }
  }
}

resource "azurerm_mssql_server_security_alert_policy" "this" {
  count = var.defender_enabled ? 1 : 0

  resource_group_name = var.resource_group_name
  server_name         = azurerm_mssql_server.this.name
  state               = "Enabled"
}
