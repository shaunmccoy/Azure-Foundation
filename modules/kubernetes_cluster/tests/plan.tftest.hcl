# Offline tests: no Azure credentials needed. Run with `terraform test`.
mock_provider "azurerm" {
  mock_resource "azurerm_kubernetes_cluster" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.ContainerService/managedClusters/example-aks"
    }
  }
}

variables {
  name                       = "example-aks"
  resource_group_name        = "rg"
  location                   = "centralus"
  subnet_id                  = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/vnet/subnets/AKS"
  log_analytics_workspace_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.OperationalInsights/workspaces/logs"

  default_node_pool = {
    vm_size = "Standard_D4ds_v5"
  }
}

run "private_defaults" {
  command = plan

  assert {
    condition     = azurerm_kubernetes_cluster.this.private_cluster_enabled && !azurerm_kubernetes_cluster.this.private_cluster_public_fqdn_enabled && azurerm_kubernetes_cluster.this.private_dns_zone_id == "System"
    error_message = "The cluster should be private with no public FQDN by default."
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.local_account_disabled && azurerm_kubernetes_cluster.this.azure_active_directory_role_based_access_control[0].azure_rbac_enabled
    error_message = "Local accounts should be disabled and Azure RBAC enabled."
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.identity[0].type == "SystemAssigned" && length(azurerm_kubernetes_cluster.this.service_principal) == 0
    error_message = "The cluster should use a managed identity, not a service principal."
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.oidc_issuer_enabled && azurerm_kubernetes_cluster.this.workload_identity_enabled
    error_message = "Workload identity should be enabled."
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.network_profile[0].network_plugin == "azure" && azurerm_kubernetes_cluster.this.network_profile[0].network_plugin_mode == "overlay" && azurerm_kubernetes_cluster.this.network_profile[0].network_policy == "cilium"
    error_message = "Networking should default to Azure CNI Overlay with Cilium."
  }

  assert {
    condition     = length(azurerm_kubernetes_cluster.this.default_node_pool[0].zones) == 3 && azurerm_kubernetes_cluster.this.default_node_pool[0].auto_scaling_enabled && azurerm_kubernetes_cluster.this.default_node_pool[0].min_count == 3
    error_message = "The system pool should autoscale across three zones with at least three nodes."
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.sku_tier == "Standard" && azurerm_kubernetes_cluster.this.automatic_upgrade_channel == "patch" && azurerm_kubernetes_cluster.this.node_os_upgrade_channel == "NodeImage"
    error_message = "The cluster should have the uptime SLA and automatic upgrades."
  }

  assert {
    condition     = !azurerm_kubernetes_cluster.this.run_command_enabled && azurerm_kubernetes_cluster.this.azure_policy_enabled && length(azurerm_kubernetes_cluster.this.microsoft_defender) == 1
    error_message = "Run command should be off; Azure Policy and Defender should be on."
  }

  assert {
    condition     = length(azurerm_kubernetes_cluster.this.linux_profile) == 0 && azurerm_kubernetes_cluster.this.dns_prefix == "example-aks"
    error_message = "No SSH key by default, and the DNS prefix should default to the name."
  }

  assert {
    condition     = one(azurerm_monitor_diagnostic_setting.this.enabled_log[*].category_group) == "allLogs"
    error_message = "All control-plane log categories should be collected by default."
  }
}

run "custom_dns_zone_with_user_assigned_identities" {
  command = plan

  variables {
    private_dns_zone_id       = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Network/privateDnsZones/privatelink.centralus.azmk8s.io"
    user_assigned_identity_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.ManagedIdentity/userAssignedIdentities/example-aks-identity"
    admin_group_object_ids    = ["00000000-0000-0000-0000-000000000031"]
    network                   = { outbound_type = "userDefinedRouting" }

    kubelet_identity = {
      user_assigned_identity_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.ManagedIdentity/userAssignedIdentities/example-kubelet-identity"
      client_id                 = "00000000-0000-0000-0000-000000000032"
      object_id                 = "00000000-0000-0000-0000-000000000033"
    }
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.identity[0].type == "UserAssigned"
    error_message = "The control plane should use the user-assigned identity."
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.dns_prefix_private_cluster == "example-aks" && azurerm_kubernetes_cluster.this.dns_prefix == null
    error_message = "A custom private DNS zone needs dns_prefix_private_cluster instead of dns_prefix."
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.network_profile[0].outbound_type == "userDefinedRouting"
    error_message = "Egress should follow the subnet's route table."
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.kubelet_identity[0].object_id == "00000000-0000-0000-0000-000000000033"
    error_message = "The kubelets should use the supplied identity."
  }
}

run "public_api_server_fixed_size_pool" {
  command = plan

  variables {
    private_cluster_enabled         = false
    api_server_authorized_ip_ranges = ["192.0.2.0/24"]
    diagnostic_log_categories       = ["kube-audit-admin", "guard"]
    maintenance_window              = null

    default_node_pool = {
      vm_size              = "Standard_D4ds_v5"
      auto_scaling_enabled = false
      node_count           = 5
    }

    linux_profile = {
      ssh_public_key = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIExampleExampleExampleExampleExampleExampleExa example"
    }
  }

  assert {
    condition     = !azurerm_kubernetes_cluster.this.private_cluster_enabled && length(azurerm_kubernetes_cluster.this.api_server_access_profile[0].authorized_ip_ranges) == 1
    error_message = "A public API server should be limited to the authorized ranges."
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.local_account_disabled
    error_message = "Local accounts stay disabled on a public cluster."
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.default_node_pool[0].node_count == 5 && azurerm_kubernetes_cluster.this.default_node_pool[0].min_count == null && azurerm_kubernetes_cluster.this.default_node_pool[0].max_count == null
    error_message = "Without the autoscaler the pool should have a fixed node count."
  }

  assert {
    condition     = length(azurerm_monitor_diagnostic_setting.this.enabled_log) == 2 && length(azurerm_kubernetes_cluster.this.maintenance_window_auto_upgrade) == 0
    error_message = "Only the listed log categories, and no maintenance window, should be configured."
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.linux_profile[0].admin_username == "azureuser"
    error_message = "The SSH profile should be configured when a key is given."
  }
}

run "rejects_public_api_server_without_ip_ranges" {
  command = plan

  variables {
    private_cluster_enabled = false
  }

  expect_failures = [var.api_server_authorized_ip_ranges]
}

run "rejects_custom_dns_zone_without_user_assigned_identity" {
  command = plan

  variables {
    private_dns_zone_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Network/privateDnsZones/privatelink.centralus.azmk8s.io"
  }

  expect_failures = [var.private_dns_zone_id]
}

run "rejects_cilium_data_plane_with_calico_policy" {
  command = plan

  variables {
    network = { policy = "calico" }
  }

  expect_failures = [var.network]
}

run "rejects_min_count_above_max_count" {
  command = plan

  variables {
    default_node_pool = {
      vm_size   = "Standard_D4ds_v5"
      min_count = 6
      max_count = 3
    }
  }

  expect_failures = [var.default_node_pool]
}

run "rejects_retired_paid_tier" {
  command = plan

  variables {
    sku_tier = "Paid"
  }

  expect_failures = [var.sku_tier]
}

run "rejects_kubelet_identity_without_control_plane_identity" {
  command = plan

  variables {
    kubelet_identity = {
      user_assigned_identity_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.ManagedIdentity/userAssignedIdentities/example-kubelet-identity"
      client_id                 = "00000000-0000-0000-0000-000000000032"
      object_id                 = "00000000-0000-0000-0000-000000000033"
    }
  }

  expect_failures = [var.kubelet_identity]
}
