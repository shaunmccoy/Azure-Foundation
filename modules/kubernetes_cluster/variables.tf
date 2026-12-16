variable "name" {
  description = "AKS cluster name."
  type        = string
}

variable "resource_group_name" {
  description = "Resource group that holds the cluster resource."
  type        = string
}

variable "location" {
  description = "Azure region."
  type        = string
}

variable "dns_prefix" {
  description = "DNS prefix of the API server name. Defaults to the cluster name."
  type        = string
  default     = null
}

variable "kubernetes_version" {
  description = "Kubernetes version. Give a minor version such as \"1.33\" and let automatic_upgrade_channel apply patches; null takes the region's current default."
  type        = string
  default     = null
}

variable "sku_tier" {
  description = "Standard (financially backed uptime SLA), Premium (adds long-term support) or Free (no SLA; non-production only)."
  type        = string
  default     = "Standard"

  validation {
    condition     = contains(["Free", "Standard", "Premium"], var.sku_tier)
    error_message = "sku_tier must be Free, Standard or Premium."
  }
}

variable "node_resource_group" {
  description = "Name for the resource group AKS creates for node resources. Null lets AKS name it."
  type        = string
  default     = null
}

variable "subnet_id" {
  description = "Subnet for the nodes. The cluster identity needs Network Contributor on it."
  type        = string
}

variable "default_node_pool" {
  description = <<-EOT
    System node pool. With auto_scaling_enabled the pool runs between min_count and max_count
    nodes; otherwise it has node_count nodes. Set only_critical_addons_enabled when workloads
    run in separate user pools (azurerm_kubernetes_cluster_node_pool, attached to the id output).
    temporary_name_for_rotation lets vm_size and similar settings change without rebuilding
    the cluster.
  EOT
  type = object({
    vm_size                      = string
    name                         = optional(string, "system")
    auto_scaling_enabled         = optional(bool, true)
    node_count                   = optional(number, 3)
    min_count                    = optional(number, 3)
    max_count                    = optional(number, 15)
    max_pods                     = optional(number, 110)
    zones                        = optional(list(string), ["1", "2", "3"])
    os_sku                       = optional(string)
    os_disk_type                 = optional(string)
    os_disk_size_gb              = optional(number)
    pod_subnet_id                = optional(string)
    host_encryption_enabled      = optional(bool, false)
    only_critical_addons_enabled = optional(bool, false)
    node_labels                  = optional(map(string))
    max_surge                    = optional(string, "10%")
    temporary_name_for_rotation  = optional(string, "systemtmp")
  })

  validation {
    condition     = can(regex("^[a-z][a-z0-9]{0,11}$", var.default_node_pool.name))
    error_message = "default_node_pool.name must be 1-12 lowercase letters and digits, starting with a letter."
  }

  validation {
    condition     = !var.default_node_pool.auto_scaling_enabled || (var.default_node_pool.min_count >= 1 && var.default_node_pool.min_count <= var.default_node_pool.max_count)
    error_message = "default_node_pool.min_count must be at least 1 and no greater than max_count."
  }
}

variable "network" {
  description = <<-EOT
    Cluster networking. The default is Azure CNI Overlay with the Cilium data plane and network
    policy: pods take addresses from pod_cidr rather than the subnet. Set plugin_mode to null for
    pods on the node subnet or on default_node_pool.pod_subnet_id. kubenet is not offered: Azure
    retires it in March 2028. With outbound_type userDefinedRouting the subnet's route table must
    send 0.0.0.0/0 to a firewall before the cluster is created.
  EOT
  type = object({
    plugin_mode    = optional(string, "overlay")
    data_plane     = optional(string, "cilium")
    policy         = optional(string, "cilium")
    pod_cidr       = optional(string)
    service_cidr   = optional(string)
    dns_service_ip = optional(string)
    outbound_type  = optional(string, "loadBalancer")
  })
  default = {}

  validation {
    condition     = var.network.plugin_mode == null ? true : var.network.plugin_mode == "overlay"
    error_message = "network.plugin_mode must be overlay or null."
  }

  validation {
    condition     = contains(["cilium", "azure"], var.network.data_plane)
    error_message = "network.data_plane must be cilium or azure."
  }

  validation {
    condition     = var.network.policy == null ? true : contains(["cilium", "azure", "calico"], var.network.policy)
    error_message = "network.policy must be cilium, azure, calico or null."
  }

  validation {
    condition     = var.network.policy == null ? true : (var.network.data_plane == "cilium") == (var.network.policy == "cilium")
    error_message = "The cilium data plane only works with the cilium network policy (or none), and the cilium policy needs the cilium data plane."
  }

  validation {
    condition     = contains(["loadBalancer", "userDefinedRouting", "managedNATGateway", "userAssignedNATGateway", "none"], var.network.outbound_type)
    error_message = "network.outbound_type must be loadBalancer, userDefinedRouting, managedNATGateway, userAssignedNATGateway or none."
  }
}

variable "private_cluster_enabled" {
  description = "Give the API server a private address only."
  type        = bool
  default     = true
}

variable "private_dns_zone_id" {
  description = "Private clusters: \"System\" (AKS creates the zone in the node resource group), \"None\" (bring your own DNS) or the ID of a privatelink.<region>.azmk8s.io zone, which also needs user_assigned_identity_id with Private DNS Zone Contributor on it."
  type        = string
  default     = "System"

  validation {
    condition     = contains(["System", "None"], var.private_dns_zone_id) || var.user_assigned_identity_id != null
    error_message = "A custom private_dns_zone_id needs user_assigned_identity_id, because the identity must hold a role on the zone before the cluster exists."
  }
}

variable "api_server_authorized_ip_ranges" {
  description = "CIDR ranges allowed to reach a public API server. Required when private_cluster_enabled is false."
  type        = list(string)
  default     = []

  validation {
    condition     = var.private_cluster_enabled || length(var.api_server_authorized_ip_ranges) > 0
    error_message = "A public API server must be limited to api_server_authorized_ip_ranges."
  }
}

variable "run_command_enabled" {
  description = "Allow `az aks command invoke`, which runs commands in the cluster through Azure Resource Manager without network line of sight."
  type        = bool
  default     = false
}

variable "user_assigned_identity_id" {
  description = "User-assigned identity for the control plane. Recommended with your own subnet, route table or private DNS zone, so its role assignments exist before the cluster does. Null uses a system-assigned identity."
  type        = string
  default     = null
}

variable "kubelet_identity" {
  description = "Existing user-assigned identity for the kubelets (e.g. one holding AcrPull). Needs user_assigned_identity_id with Managed Identity Operator on it. Null lets AKS create one."
  type = object({
    user_assigned_identity_id = string
    client_id                 = string
    object_id                 = string
  })
  default = null

  validation {
    condition     = var.kubelet_identity == null || var.user_assigned_identity_id != null
    error_message = "kubelet_identity needs user_assigned_identity_id for the control plane."
  }
}

variable "tenant_id" {
  description = "Microsoft Entra tenant that authenticates cluster users. Null uses the subscription's tenant."
  type        = string
  default     = null
}

variable "admin_group_object_ids" {
  description = "Entra ID groups that get cluster-admin. Other access is granted with Azure RBAC roles for Kubernetes on the cluster's id."
  type        = list(string)
  default     = []
}

variable "linux_profile" {
  description = "SSH access to the nodes. Null (the default) provisions no SSH key."
  type = object({
    ssh_public_key = string
    admin_username = optional(string, "azureuser")
  })
  default = null
}

variable "automatic_upgrade_channel" {
  description = "Cluster auto-upgrade channel: patch, stable, rapid or node-image. Null turns automatic upgrades off."
  type        = string
  default     = "patch"

  validation {
    condition     = var.automatic_upgrade_channel == null ? true : contains(["patch", "stable", "rapid", "node-image"], var.automatic_upgrade_channel)
    error_message = "automatic_upgrade_channel must be patch, stable, rapid, node-image or null."
  }
}

variable "node_os_upgrade_channel" {
  description = "Node OS auto-upgrade channel: NodeImage, SecurityPatch, Unmanaged or None."
  type        = string
  default     = "NodeImage"

  validation {
    condition     = contains(["NodeImage", "SecurityPatch", "Unmanaged", "None"], var.node_os_upgrade_channel)
    error_message = "node_os_upgrade_channel must be NodeImage, SecurityPatch, Unmanaged or None."
  }
}

variable "maintenance_window" {
  description = "When automatic cluster and node OS upgrades may run. Null lets Azure choose."
  type = object({
    frequency   = optional(string, "Weekly")
    interval    = optional(number, 1)
    day_of_week = optional(string, "Sunday")
    start_time  = optional(string, "00:00")
    utc_offset  = optional(string, "+00:00")
    duration    = optional(number, 4)
  })
  default = {}

  validation {
    condition     = var.maintenance_window == null ? true : var.maintenance_window.duration >= 4 && var.maintenance_window.duration <= 24
    error_message = "maintenance_window.duration must be between 4 and 24 hours."
  }
}

variable "azure_policy_enabled" {
  description = "Install the Azure Policy add-on (Gatekeeper)."
  type        = bool
  default     = true
}

variable "key_vault_secrets_provider_enabled" {
  description = "Install the Key Vault Secrets Store CSI driver, with secret rotation."
  type        = bool
  default     = true
}

variable "microsoft_defender_enabled" {
  description = "Install the Microsoft Defender for Containers sensor, reporting to log_analytics_workspace_id."
  type        = bool
  default     = true
}

variable "disk_encryption_set_id" {
  description = "Disk encryption set for node OS and data disks (customer-managed key)."
  type        = string
  default     = null
}

variable "log_analytics_workspace_id" {
  description = "Log Analytics workspace that receives control-plane diagnostics and Defender data."
  type        = string
}

variable "diagnostic_log_categories" {
  description = "Control-plane log categories to collect. Null collects all of them, including the full kube-audit log, which is large; a common narrower set is kube-audit-admin, kube-apiserver, kube-controller-manager, cluster-autoscaler and guard."
  type        = list(string)
  default     = null
}

variable "tags" {
  description = "Tags applied to every resource."
  type        = map(string)
  default     = {}
}
