resource "azurerm_data_factory" "this" {
  name                = var.name
  resource_group_name = var.resource_group_name
  location            = var.location
  tags                = var.tags

  public_network_enabled          = var.public_network_access_enabled
  managed_virtual_network_enabled = var.managed_virtual_network_enabled

  # Linked services authenticate as this identity instead of with stored keys.
  identity {
    type         = length(var.identity_ids) == 0 ? "SystemAssigned" : "SystemAssigned, UserAssigned"
    identity_ids = length(var.identity_ids) == 0 ? null : var.identity_ids
  }

  dynamic "vsts_configuration" {
    for_each = var.azure_devops_repo == null ? [] : [var.azure_devops_repo]

    content {
      account_name       = vsts_configuration.value.account_name
      project_name       = vsts_configuration.value.project_name
      repository_name    = vsts_configuration.value.repository_name
      branch_name        = vsts_configuration.value.branch_name
      root_folder        = vsts_configuration.value.root_folder
      tenant_id          = vsts_configuration.value.tenant_id
      publishing_enabled = vsts_configuration.value.publishing_enabled
    }
  }

  dynamic "github_configuration" {
    for_each = var.github_repo == null ? [] : [var.github_repo]

    content {
      account_name       = github_configuration.value.account_name
      repository_name    = github_configuration.value.repository_name
      git_url            = github_configuration.value.git_url
      branch_name        = github_configuration.value.branch_name
      root_folder        = github_configuration.value.root_folder
      publishing_enabled = github_configuration.value.publishing_enabled
    }
  }

  dynamic "global_parameter" {
    for_each = var.global_parameters

    content {
      name  = global_parameter.key
      type  = global_parameter.value.type
      value = global_parameter.value.value
    }
  }
}

# Without this the built-in AutoResolve runtime runs outside the managed virtual network
# and cannot use managed private endpoints.
resource "azurerm_data_factory_integration_runtime_azure" "managed" {
  count = var.managed_virtual_network_enabled ? 1 : 0

  name                    = var.managed_integration_runtime_name
  data_factory_id         = azurerm_data_factory.this.id
  location                = "AutoResolve"
  virtual_network_enabled = true
}

resource "azurerm_data_factory_managed_private_endpoint" "this" {
  for_each = var.managed_private_endpoints

  name               = each.key
  data_factory_id    = azurerm_data_factory.this.id
  target_resource_id = each.value.target_resource_id
  subresource_name   = each.value.subresource_name
  fqdns              = each.value.fqdns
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
    private_connection_resource_id = azurerm_data_factory.this.id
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

resource "azurerm_monitor_diagnostic_setting" "this" {
  name                       = "LOGANALYTICS-DIAGNOSTICS"
  target_resource_id         = azurerm_data_factory.this.id
  log_analytics_workspace_id = var.log_analytics_workspace_id

  # Resource-specific tables (ADFPipelineRun, ADFActivityRun, ...) instead of AzureDiagnostics.
  log_analytics_destination_type = "Dedicated"

  enabled_log {
    category_group = "allLogs"
  }

  enabled_metric {
    category = "AllMetrics"
  }
}
