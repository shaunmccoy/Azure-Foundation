locals {
  linux = var.os_type == "Linux"

  identity_type = length(var.identity_ids) > 0 ? "SystemAssigned, UserAssigned" : "SystemAssigned"
  identity_ids  = length(var.identity_ids) > 0 ? var.identity_ids : null

  # The provider addresses host storage by account name; callers pass the ID.
  storage_account_name = reverse(split("/", var.storage_account_id))[0]

  # Blob for host state and deployment packages; queue and table for triggers and Durable Functions.
  storage_roles = var.storage_role_assignments_enabled ? toset([
    "Storage Blob Data Owner",
    "Storage Queue Data Contributor",
    "Storage Table Data Contributor",
  ]) : toset([])

  # Exactly one of the two resources exists.
  id               = one(concat(azurerm_linux_function_app.this[*].id, azurerm_windows_function_app.this[*].id))
  name             = one(concat(azurerm_linux_function_app.this[*].name, azurerm_windows_function_app.this[*].name))
  default_hostname = one(concat(azurerm_linux_function_app.this[*].default_hostname, azurerm_windows_function_app.this[*].default_hostname))
  principal_id     = one(concat(azurerm_linux_function_app.this[*].identity[0].principal_id, azurerm_windows_function_app.this[*].identity[0].principal_id))
}

resource "azurerm_linux_function_app" "this" {
  count = local.linux ? 1 : 0

  name                        = var.name
  resource_group_name         = var.resource_group_name
  location                    = var.location
  service_plan_id             = var.service_plan_id
  functions_extension_version = "~4"
  app_settings                = var.app_settings
  tags                        = var.tags

  # Host storage with the app's identity: no account key in configuration or state.
  storage_account_name          = local.storage_account_name
  storage_uses_managed_identity = true

  # Both features work only with a storage connection string (the legacy dashboard log and an
  # Azure Files content share), so they are off. Deploy as a package (run-from-package).
  builtin_logging_enabled      = false
  content_share_force_disabled = true

  https_only = true

  # Publishing with basic credentials (FTP, Web Deploy, SCM) is off; deploy with Entra ID.
  ftp_publish_basic_authentication_enabled       = false
  webdeploy_publish_basic_authentication_enabled = false

  public_network_access_enabled   = var.public_network_access_enabled
  virtual_network_subnet_id       = var.virtual_network_subnet_id
  key_vault_reference_identity_id = var.key_vault_reference_identity_id

  identity {
    type         = local.identity_type
    identity_ids = local.identity_ids
  }

  site_config {
    always_on           = var.always_on
    ftps_state          = "Disabled"
    http2_enabled       = true
    minimum_tls_version = var.minimum_tls_version

    scm_minimum_tls_version     = var.minimum_tls_version
    scm_use_main_ip_restriction = true

    # Takes effect only with VNet integration: all outbound traffic then follows the subnet's routes.
    vnet_route_all_enabled = true

    application_insights_connection_string = var.application_insights_connection_string

    dynamic "application_stack" {
      for_each = var.application_stack == null ? [] : [var.application_stack]

      content {
        dotnet_version              = application_stack.value.dotnet_version
        use_dotnet_isolated_runtime = application_stack.value.use_dotnet_isolated_runtime
        node_version                = application_stack.value.node_version
        python_version              = application_stack.value.python_version
        java_version                = application_stack.value.java_version
        powershell_core_version     = application_stack.value.powershell_core_version
        use_custom_runtime          = application_stack.value.use_custom_runtime
      }
    }
  }
}

resource "azurerm_windows_function_app" "this" {
  count = local.linux ? 0 : 1

  name                        = var.name
  resource_group_name         = var.resource_group_name
  location                    = var.location
  service_plan_id             = var.service_plan_id
  functions_extension_version = "~4"
  app_settings                = var.app_settings
  tags                        = var.tags

  storage_account_name          = local.storage_account_name
  storage_uses_managed_identity = true

  builtin_logging_enabled      = false
  content_share_force_disabled = true

  https_only = true

  ftp_publish_basic_authentication_enabled       = false
  webdeploy_publish_basic_authentication_enabled = false

  public_network_access_enabled   = var.public_network_access_enabled
  virtual_network_subnet_id       = var.virtual_network_subnet_id
  key_vault_reference_identity_id = var.key_vault_reference_identity_id

  identity {
    type         = local.identity_type
    identity_ids = local.identity_ids
  }

  site_config {
    always_on           = var.always_on
    ftps_state          = "Disabled"
    http2_enabled       = true
    minimum_tls_version = var.minimum_tls_version

    scm_minimum_tls_version     = var.minimum_tls_version
    scm_use_main_ip_restriction = true

    vnet_route_all_enabled = true

    application_insights_connection_string = var.application_insights_connection_string

    dynamic "application_stack" {
      for_each = var.application_stack == null ? [] : [var.application_stack]

      content {
        dotnet_version              = application_stack.value.dotnet_version
        use_dotnet_isolated_runtime = application_stack.value.use_dotnet_isolated_runtime
        node_version                = application_stack.value.node_version
        java_version                = application_stack.value.java_version
        powershell_core_version     = application_stack.value.powershell_core_version
        use_custom_runtime          = application_stack.value.use_custom_runtime
      }
    }
  }
}

resource "azurerm_role_assignment" "storage" {
  for_each = local.storage_roles

  scope                = var.storage_account_id
  role_definition_name = each.value
  principal_id         = local.principal_id
  principal_type       = "ServicePrincipal"
}

resource "azurerm_private_endpoint" "this" {
  count = var.private_endpoint == null ? 0 : 1

  name                = "PRIVATELINK-FUNC-${upper(var.name)}"
  location            = var.location
  resource_group_name = coalesce(var.private_endpoint.resource_group_name, var.resource_group_name)
  subnet_id           = var.private_endpoint.subnet_id
  tags                = var.tags

  private_service_connection {
    name                           = var.name
    private_connection_resource_id = local.id
    is_manual_connection           = false
    subresource_names              = ["sites"]
  }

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
  target_resource_id         = local.id
  log_analytics_workspace_id = var.log_analytics_workspace_id

  enabled_log {
    category_group = "allLogs"
  }

  enabled_metric {
    category = "AllMetrics"
  }
}
