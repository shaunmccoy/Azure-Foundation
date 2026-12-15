locals {
  linux = var.os_type == "Linux"

  identity_type = length(var.identity_ids) > 0 ? "SystemAssigned, UserAssigned" : "SystemAssigned"
  identity_ids  = length(var.identity_ids) > 0 ? var.identity_ids : null

  stack     = var.application_stack
  container = try(local.stack.docker_image_name, null) != null

  # The portal and deployment tooling read the Windows runtime from current_stack.
  windows_current_stack = local.stack == null ? null : (
    local.stack.dotnet_version != null ? "dotnet" :
    local.stack.node_version != null ? "node" :
    local.stack.java_version != null ? "java" :
    local.stack.php_version != null ? "php" : null
  )

  # Azure's own behaviour: the first allow rule turns the unmatched-traffic action to Deny.
  ip_restriction_default_action = length(var.ip_restrictions) > 0 ? "Deny" : "Allow"

  # Exactly one of the two resources exists.
  id                = one(concat(azurerm_linux_web_app.this[*].id, azurerm_windows_web_app.this[*].id))
  name              = one(concat(azurerm_linux_web_app.this[*].name, azurerm_windows_web_app.this[*].name))
  default_hostname  = one(concat(azurerm_linux_web_app.this[*].default_hostname, azurerm_windows_web_app.this[*].default_hostname))
  principal_id      = one(concat(azurerm_linux_web_app.this[*].identity[0].principal_id, azurerm_windows_web_app.this[*].identity[0].principal_id))
  outbound_ip_addrs = one(concat(azurerm_linux_web_app.this[*].outbound_ip_address_list, azurerm_windows_web_app.this[*].outbound_ip_address_list))
}

resource "azurerm_linux_web_app" "this" {
  count = local.linux ? 1 : 0

  name                = var.name
  resource_group_name = var.resource_group_name
  location            = var.location
  service_plan_id     = var.service_plan_id
  app_settings        = var.app_settings
  tags                = var.tags

  https_only              = true
  client_affinity_enabled = var.client_affinity_enabled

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
    websockets_enabled  = var.websockets_enabled

    scm_minimum_tls_version     = var.minimum_tls_version
    scm_use_main_ip_restriction = true

    # Takes effect only with VNet integration: all outbound traffic then follows the subnet's routes.
    vnet_route_all_enabled = true

    health_check_path                 = var.health_check_path
    health_check_eviction_time_in_min = var.health_check_path == null ? null : var.health_check_eviction_time_in_min

    container_registry_use_managed_identity       = local.container ? true : null
    container_registry_managed_identity_client_id = local.container ? local.stack.container_registry_identity_client_id : null

    ip_restriction_default_action = local.ip_restriction_default_action

    dynamic "application_stack" {
      for_each = local.stack == null ? [] : [local.stack]

      content {
        dotnet_version      = application_stack.value.dotnet_version
        node_version        = application_stack.value.node_version
        python_version      = application_stack.value.python_version
        php_version         = application_stack.value.php_version
        java_version        = application_stack.value.java_version
        java_server         = application_stack.value.java_server
        java_server_version = application_stack.value.java_server_version
        docker_image_name   = application_stack.value.docker_image_name
        docker_registry_url = application_stack.value.docker_registry_url
      }
    }

    dynamic "ip_restriction" {
      for_each = var.ip_restrictions

      content {
        name                      = ip_restriction.key
        priority                  = ip_restriction.value.priority
        action                    = "Allow"
        ip_address                = ip_restriction.value.ip_address
        service_tag               = ip_restriction.value.service_tag
        virtual_network_subnet_id = ip_restriction.value.virtual_network_subnet_id

        headers = length(ip_restriction.value.front_door_ids) == 0 ? null : [{
          x_azure_fdid      = ip_restriction.value.front_door_ids
          x_fd_health_probe = null
          x_forwarded_for   = null
          x_forwarded_host  = null
        }]
      }
    }
  }
}

resource "azurerm_windows_web_app" "this" {
  count = local.linux ? 0 : 1

  name                = var.name
  resource_group_name = var.resource_group_name
  location            = var.location
  service_plan_id     = var.service_plan_id
  app_settings        = var.app_settings
  tags                = var.tags

  https_only              = true
  client_affinity_enabled = var.client_affinity_enabled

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
    websockets_enabled  = var.websockets_enabled

    scm_minimum_tls_version     = var.minimum_tls_version
    scm_use_main_ip_restriction = true

    vnet_route_all_enabled = true

    health_check_path                 = var.health_check_path
    health_check_eviction_time_in_min = var.health_check_path == null ? null : var.health_check_eviction_time_in_min

    container_registry_use_managed_identity       = local.container ? true : null
    container_registry_managed_identity_client_id = local.container ? local.stack.container_registry_identity_client_id : null

    ip_restriction_default_action = local.ip_restriction_default_action

    dynamic "application_stack" {
      for_each = local.stack == null ? [] : [local.stack]

      content {
        current_stack       = local.windows_current_stack
        dotnet_version      = application_stack.value.dotnet_version
        node_version        = application_stack.value.node_version
        php_version         = application_stack.value.php_version
        java_version        = application_stack.value.java_version
        tomcat_version      = application_stack.value.tomcat_version
        docker_image_name   = application_stack.value.docker_image_name
        docker_registry_url = application_stack.value.docker_registry_url

        # Java without Tomcat runs the app's own embedded server (Java SE).
        java_embedded_server_enabled = application_stack.value.java_version != null && application_stack.value.tomcat_version == null ? true : null
      }
    }

    dynamic "ip_restriction" {
      for_each = var.ip_restrictions

      content {
        name                      = ip_restriction.key
        priority                  = ip_restriction.value.priority
        action                    = "Allow"
        ip_address                = ip_restriction.value.ip_address
        service_tag               = ip_restriction.value.service_tag
        virtual_network_subnet_id = ip_restriction.value.virtual_network_subnet_id

        headers = length(ip_restriction.value.front_door_ids) == 0 ? null : [{
          x_azure_fdid      = ip_restriction.value.front_door_ids
          x_fd_health_probe = null
          x_forwarded_for   = null
          x_forwarded_host  = null
        }]
      }
    }
  }
}

resource "azurerm_private_endpoint" "this" {
  count = var.private_endpoint == null ? 0 : 1

  name                = "PRIVATELINK-APP-${upper(var.name)}"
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
