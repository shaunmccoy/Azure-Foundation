variable "name" {
  description = "Machine Learning workspace name (3-33 letters, digits, hyphens and underscores)."
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z0-9][A-Za-z0-9_-]{2,32}$", var.name))
    error_message = "name must be 3-33 characters: letters, digits, hyphens and underscores, starting with a letter or digit."
  }
}

variable "resource_group_name" {
  description = "Resource group that holds the workspace."
  type        = string
}

variable "location" {
  description = "Azure region."
  type        = string
}

variable "friendly_name" {
  description = "Display name shown in Machine Learning studio."
  type        = string
  default     = null
}

variable "description" {
  description = "Description shown in Machine Learning studio."
  type        = string
  default     = null
}

variable "storage_account_id" {
  description = "Existing storage account for the workspace's default datastore. Cannot be changed after creation."
  type        = string
}

variable "storage_account_access_type" {
  description = "How the workspace reaches its storage account: Identity (Entra ID, works with shared keys disabled) or AccessKey."
  type        = string
  default     = "Identity"

  validation {
    condition     = contains(["Identity", "AccessKey"], var.storage_account_access_type)
    error_message = "storage_account_access_type must be Identity or AccessKey."
  }
}

variable "key_vault_id" {
  description = "Existing Key Vault for workspace secrets. Cannot be changed after creation."
  type        = string
}

variable "container_registry_id" {
  description = "Existing Premium container registry for environment images. Null lets Azure create one on first use."
  type        = string
  default     = null
}

variable "image_build_compute_name" {
  description = "Compute cluster that builds environment images. Needed when the container registry has no public access and the managed network is disabled."
  type        = string
  default     = null
}

variable "identity_ids" {
  description = "User-assigned identities to attach in addition to the system-assigned identity."
  type        = list(string)
  default     = []
}

variable "high_business_impact" {
  description = "Reduce the diagnostic data Microsoft collects and encrypt more of the managed environment. Cannot be changed after creation."
  type        = bool
  default     = false
}

variable "public_network_access_enabled" {
  description = "Allow the workspace, studio and endpoints over the internet. Leave false and use private_endpoint."
  type        = bool
  default     = false
}

variable "private_endpoint" {
  description = "Private endpoint for the workspace (sub-resource amlworkspace). Pass both the privatelink.api.azureml.ms and privatelink.notebooks.azure.net zones. Null creates none."
  type = object({
    subnet_id            = string
    private_dns_zone_ids = optional(list(string), [])
  })
  default = null
}

variable "private_endpoint_resource_group_name" {
  description = "Resource group for the private endpoint. Defaults to the workspace's resource group."
  type        = string
  default     = null
}

variable "managed_network_isolation_mode" {
  description = "Workspace managed virtual network for compute: AllowInternetOutbound, AllowOnlyApprovedOutbound (blocks data exfiltration; add outbound rules) or Disabled."
  type        = string
  default     = "AllowInternetOutbound"

  validation {
    condition     = contains(["AllowInternetOutbound", "AllowOnlyApprovedOutbound", "Disabled"], var.managed_network_isolation_mode)
    error_message = "managed_network_isolation_mode must be AllowInternetOutbound, AllowOnlyApprovedOutbound or Disabled."
  }
}

variable "outbound_private_endpoints" {
  description = "Managed-network private endpoints to other resources: rule name => { service_resource_id, sub_resource_target, spark_enabled }. The workspace's own storage, vault and registry get theirs automatically."
  type = map(object({
    service_resource_id = string
    sub_resource_target = string
    spark_enabled       = optional(bool, false)
  }))
  default = {}

  validation {
    condition     = length(var.outbound_private_endpoints) == 0 || var.managed_network_isolation_mode != "Disabled"
    error_message = "outbound_private_endpoints need a managed network."
  }
}

variable "outbound_fqdns" {
  description = "FQDNs compute may reach in AllowOnlyApprovedOutbound mode: rule name => FQDN. FQDN rules add an Azure Firewall to the managed network, which is billed."
  type        = map(string)
  default     = {}

  validation {
    condition     = length(var.outbound_fqdns) == 0 || var.managed_network_isolation_mode == "AllowOnlyApprovedOutbound"
    error_message = "outbound_fqdns only apply in AllowOnlyApprovedOutbound mode."
  }
}

variable "log_analytics_workspace_id" {
  description = "Log Analytics workspace for diagnostics and the workspace's Application Insights component."
  type        = string
}

variable "tags" {
  description = "Tags applied to every resource."
  type        = map(string)
  default     = {}
}
