resource "azurerm_storage_data_lake_gen2_filesystem" "this" {
  name               = var.filesystem_name
  storage_account_id = var.storage_account_id
}

# Only for workspaces that keep SQL logins. Lives in state and in the caller's Key Vault, never in code.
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

resource "azurerm_synapse_workspace" "this" {
  name                        = var.name
  resource_group_name         = var.resource_group_name
  location                    = var.location
  managed_resource_group_name = var.managed_resource_group_name
  tags                        = var.tags

  storage_data_lake_gen2_filesystem_id = azurerm_storage_data_lake_gen2_filesystem.this.id

  azuread_authentication_only      = var.entra_authentication_only
  sql_administrator_login          = one(var.sql_administrator[*].login)
  sql_administrator_login_password = one(random_password.sql_administrator[*].result)

  public_network_access_enabled        = length(var.firewall_rules) > 0
  managed_virtual_network_enabled      = var.managed_virtual_network_enabled
  data_exfiltration_protection_enabled = var.data_exfiltration_protection_enabled
  linking_allowed_for_aad_tenant_ids   = var.linking_allowed_for_aad_tenant_ids

  identity {
    type = "SystemAssigned"
  }
}

resource "azurerm_synapse_workspace_aad_admin" "this" {
  synapse_workspace_id = azurerm_synapse_workspace.this.id
  login                = var.entra_administrator.login
  object_id            = var.entra_administrator.object_id
  tenant_id            = var.entra_administrator.tenant_id
}

# The workspace reads and writes its default filesystem as its own identity, not with account keys.
resource "azurerm_role_assignment" "filesystem" {
  scope                = "${var.storage_account_id}/blobServices/default/containers/${azurerm_storage_data_lake_gen2_filesystem.this.name}"
  role_definition_name = "Storage Blob Data Contributor"
  principal_id         = azurerm_synapse_workspace.this.identity[0].principal_id
  principal_type       = "ServicePrincipal"
}

resource "azurerm_synapse_firewall_rule" "this" {
  for_each = var.firewall_rules

  name                 = each.key
  synapse_workspace_id = azurerm_synapse_workspace.this.id
  start_ip_address     = each.value.start_ip_address
  end_ip_address       = each.value.end_ip_address
}

resource "azurerm_synapse_sql_pool" "this" {
  for_each = var.sql_pools

  name                      = each.key
  synapse_workspace_id      = azurerm_synapse_workspace.this.id
  sku_name                  = each.value.sku_name
  collation                 = each.value.collation
  storage_account_type      = each.value.storage_account_type
  geo_backup_policy_enabled = each.value.storage_account_type == "GRS"
  data_encrypted            = true
  tags                      = var.tags
}

# Role assignments and managed private endpoints go through the workspace's Dev endpoint,
# so the firewall rules that let Terraform in must exist first.
resource "azurerm_synapse_role_assignment" "this" {
  for_each = var.role_assignments

  synapse_workspace_id = azurerm_synapse_workspace.this.id
  role_name            = each.value.role_name
  principal_id         = each.value.principal_id
  principal_type       = each.value.principal_type

  depends_on = [azurerm_synapse_firewall_rule.this, azurerm_private_endpoint.this]
}

resource "azurerm_synapse_managed_private_endpoint" "this" {
  for_each = var.managed_private_endpoints

  name                 = each.key
  synapse_workspace_id = azurerm_synapse_workspace.this.id
  target_resource_id   = each.value.target_resource_id
  subresource_name     = each.value.subresource_name

  depends_on = [azurerm_synapse_firewall_rule.this, azurerm_private_endpoint.this]
}

resource "azurerm_private_endpoint" "this" {
  for_each = var.private_endpoints

  name                = "PRIVATELINK-${upper(each.key)}-${upper(var.name)}"
  location            = var.location
  resource_group_name = coalesce(var.private_endpoint_resource_group_name, var.resource_group_name)
  subnet_id           = each.value.subnet_id
  tags                = var.tags

  private_service_connection {
    name                           = "${var.name}-${each.key}"
    private_connection_resource_id = azurerm_synapse_workspace.this.id
    is_manual_connection           = false
    subresource_names              = [each.key]
  }

  dynamic "private_dns_zone_group" {
    for_each = length(each.value.private_dns_zone_ids) == 0 ? [] : [each.value.private_dns_zone_ids]

    content {
      name                 = "default"
      private_dns_zone_ids = private_dns_zone_group.value
    }
  }
}

# Workspace auditing covers the serverless pool and every dedicated pool. With the Azure
# Monitor target, audit records leave through the diagnostic settings below; no storage key.
resource "azurerm_synapse_workspace_extended_auditing_policy" "this" {
  synapse_workspace_id   = azurerm_synapse_workspace.this.id
  log_monitoring_enabled = true
}

resource "azurerm_monitor_diagnostic_setting" "this" {
  name                       = "LOGANALYTICS-DIAGNOSTICS"
  target_resource_id         = azurerm_synapse_workspace.this.id
  log_analytics_workspace_id = var.log_analytics_workspace_id

  enabled_log {
    category_group = "allLogs"
  }

  enabled_metric {
    category = "AllMetrics"
  }
}

resource "azurerm_monitor_diagnostic_setting" "sql_pool" {
  for_each = var.sql_pools

  name                       = "LOGANALYTICS-DIAGNOSTICS"
  target_resource_id         = azurerm_synapse_sql_pool.this[each.key].id
  log_analytics_workspace_id = var.log_analytics_workspace_id

  enabled_log {
    category_group = "allLogs"
  }

  enabled_metric {
    category = "AllMetrics"
  }
}
