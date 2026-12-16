locals {
  pool = var.default_node_pool

  # A custom private DNS zone changes which DNS prefix argument AKS accepts.
  custom_private_dns_zone = var.private_cluster_enabled && !contains(["System", "None"], var.private_dns_zone_id)
  dns_prefix              = coalesce(var.dns_prefix, var.name)
}

resource "azurerm_kubernetes_cluster" "this" {
  name                = var.name
  resource_group_name = var.resource_group_name
  location            = var.location
  kubernetes_version  = var.kubernetes_version
  sku_tier            = var.sku_tier
  node_resource_group = var.node_resource_group
  tags                = var.tags

  dns_prefix                 = local.custom_private_dns_zone ? null : local.dns_prefix
  dns_prefix_private_cluster = local.custom_private_dns_zone ? local.dns_prefix : null

  private_cluster_enabled             = var.private_cluster_enabled
  private_dns_zone_id                 = var.private_cluster_enabled ? var.private_dns_zone_id : null
  private_cluster_public_fqdn_enabled = false
  run_command_enabled                 = var.run_command_enabled

  # Entra ID sign-in with Azure RBAC for Kubernetes authorization; no shared admin certificate.
  local_account_disabled            = true
  role_based_access_control_enabled = true

  azure_active_directory_role_based_access_control {
    tenant_id              = var.tenant_id
    admin_group_object_ids = var.admin_group_object_ids
    azure_rbac_enabled     = true
  }

  # Lets pods exchange Kubernetes service account tokens for Entra ID tokens (no stored secrets).
  oidc_issuer_enabled       = true
  workload_identity_enabled = true

  automatic_upgrade_channel = var.automatic_upgrade_channel
  node_os_upgrade_channel   = var.node_os_upgrade_channel

  azure_policy_enabled         = var.azure_policy_enabled
  disk_encryption_set_id       = var.disk_encryption_set_id
  image_cleaner_enabled        = true
  image_cleaner_interval_hours = 168

  identity {
    type         = var.user_assigned_identity_id == null ? "SystemAssigned" : "UserAssigned"
    identity_ids = var.user_assigned_identity_id == null ? null : [var.user_assigned_identity_id]
  }

  dynamic "kubelet_identity" {
    for_each = var.kubelet_identity == null ? [] : [var.kubelet_identity]

    content {
      user_assigned_identity_id = kubelet_identity.value.user_assigned_identity_id
      client_id                 = kubelet_identity.value.client_id
      object_id                 = kubelet_identity.value.object_id
    }
  }

  default_node_pool {
    name           = local.pool.name
    vm_size        = local.pool.vm_size
    vnet_subnet_id = var.subnet_id
    pod_subnet_id  = local.pool.pod_subnet_id
    zones          = local.pool.zones

    # With the autoscaler on, the node count is its business, not Terraform's.
    auto_scaling_enabled = local.pool.auto_scaling_enabled
    node_count           = local.pool.auto_scaling_enabled ? null : local.pool.node_count
    min_count            = local.pool.auto_scaling_enabled ? local.pool.min_count : null
    max_count            = local.pool.auto_scaling_enabled ? local.pool.max_count : null
    max_pods             = local.pool.max_pods

    os_sku                       = local.pool.os_sku
    os_disk_type                 = local.pool.os_disk_type
    os_disk_size_gb              = local.pool.os_disk_size_gb
    host_encryption_enabled      = local.pool.host_encryption_enabled
    only_critical_addons_enabled = local.pool.only_critical_addons_enabled
    node_labels                  = local.pool.node_labels
    temporary_name_for_rotation  = local.pool.temporary_name_for_rotation

    upgrade_settings {
      max_surge = local.pool.max_surge
    }
  }

  network_profile {
    network_plugin      = "azure"
    network_plugin_mode = var.network.plugin_mode
    network_data_plane  = var.network.data_plane
    network_policy      = var.network.policy
    pod_cidr            = var.network.pod_cidr
    service_cidr        = var.network.service_cidr
    dns_service_ip      = var.network.dns_service_ip
    outbound_type       = var.network.outbound_type
    load_balancer_sku   = "standard"
  }

  # Node pools are declared in Terraform; node auto-provisioning (Karpenter) would create its own.
  node_provisioning_profile {
    mode = "Manual"
  }

  dynamic "api_server_access_profile" {
    for_each = var.private_cluster_enabled ? [] : [var.api_server_authorized_ip_ranges]

    content {
      authorized_ip_ranges = api_server_access_profile.value
    }
  }

  dynamic "linux_profile" {
    for_each = var.linux_profile == null ? [] : [var.linux_profile]

    content {
      admin_username = linux_profile.value.admin_username

      ssh_key {
        key_data = linux_profile.value.ssh_public_key
      }
    }
  }

  dynamic "maintenance_window_auto_upgrade" {
    for_each = var.maintenance_window == null ? [] : [var.maintenance_window]

    content {
      frequency   = maintenance_window_auto_upgrade.value.frequency
      interval    = maintenance_window_auto_upgrade.value.interval
      day_of_week = maintenance_window_auto_upgrade.value.day_of_week
      start_time  = maintenance_window_auto_upgrade.value.start_time
      utc_offset  = maintenance_window_auto_upgrade.value.utc_offset
      duration    = maintenance_window_auto_upgrade.value.duration
    }
  }

  dynamic "maintenance_window_node_os" {
    for_each = var.maintenance_window == null ? [] : [var.maintenance_window]

    content {
      frequency   = maintenance_window_node_os.value.frequency
      interval    = maintenance_window_node_os.value.interval
      day_of_week = maintenance_window_node_os.value.day_of_week
      start_time  = maintenance_window_node_os.value.start_time
      utc_offset  = maintenance_window_node_os.value.utc_offset
      duration    = maintenance_window_node_os.value.duration
    }
  }

  dynamic "key_vault_secrets_provider" {
    for_each = var.key_vault_secrets_provider_enabled ? [1] : []

    content {
      secret_rotation_enabled = true
    }
  }

  dynamic "microsoft_defender" {
    for_each = var.microsoft_defender_enabled ? [1] : []

    content {
      log_analytics_workspace_id = var.log_analytics_workspace_id
    }
  }
}

resource "azurerm_monitor_diagnostic_setting" "this" {
  name                       = "LOGANALYTICS-DIAGNOSTICS"
  target_resource_id         = azurerm_kubernetes_cluster.this.id
  log_analytics_workspace_id = var.log_analytics_workspace_id

  # Resource-specific tables (AKSAudit, AKSControlPlane) instead of AzureDiagnostics.
  log_analytics_destination_type = "Dedicated"

  dynamic "enabled_log" {
    for_each = var.diagnostic_log_categories == null ? ["allLogs"] : []

    content {
      category_group = enabled_log.value
    }
  }

  dynamic "enabled_log" {
    for_each = var.diagnostic_log_categories == null ? [] : var.diagnostic_log_categories

    content {
      category = enabled_log.value
    }
  }

  enabled_metric {
    category = "AllMetrics"
  }
}
