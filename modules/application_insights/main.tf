# No diagnostic setting: a workspace-based component already stores its telemetry in the
# workspace, and exporting it there again would duplicate (and double-bill) every record.
resource "azurerm_application_insights" "this" {
  name                = var.name
  resource_group_name = var.resource_group_name
  location            = var.location
  application_type    = var.application_type
  workspace_id        = var.log_analytics_workspace_id
  tags                = var.tags

  retention_in_days    = var.retention_in_days
  sampling_percentage  = var.sampling_percentage
  daily_data_cap_in_gb = var.daily_data_cap_in_gb
  ip_masking_enabled   = var.ip_masking_enabled

  local_authentication_enabled = var.local_authentication_enabled
  internet_ingestion_enabled   = var.internet_ingestion_enabled
  internet_query_enabled       = var.internet_query_enabled
}

# Application Insights has no private endpoint of its own; private access goes through
# the private endpoint of an Azure Monitor private link scope.
resource "azurerm_monitor_private_link_scoped_service" "this" {
  count = var.private_link_scope == null ? 0 : 1

  name                = var.name
  resource_group_name = var.private_link_scope.resource_group_name
  scope_name          = var.private_link_scope.name
  linked_resource_id  = azurerm_application_insights.this.id
}

resource "azurerm_role_assignment" "this" {
  for_each = var.role_assignments

  scope                = azurerm_application_insights.this.id
  role_definition_name = each.value.role_definition_name
  principal_id         = each.value.principal_id
}
