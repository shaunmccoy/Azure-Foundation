variable "name" {
  description = "Synapse workspace name (1-50 lowercase letters, digits and hyphens, globally unique)."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9]([a-z0-9-]{0,48}[a-z0-9])?$", var.name))
    error_message = "name must be 1-50 characters: lowercase letters, digits and hyphens, not starting or ending with a hyphen."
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

variable "managed_resource_group_name" {
  description = "Name for the resource group Synapse manages. Null lets Azure generate one."
  type        = string
  default     = null
}

variable "storage_account_id" {
  description = "Data Lake Storage Gen2 account (hierarchical namespace on) for the workspace's default filesystem."
  type        = string
}

variable "filesystem_name" {
  description = "Default filesystem, created by this module in storage_account_id. The identity running Terraform needs Storage Blob Data Owner on the account and network access to it."
  type        = string
  default     = "synapse"

  validation {
    condition     = can(regex("^[a-z0-9]([a-z0-9]|-[a-z0-9]){2,62}$", var.filesystem_name))
    error_message = "filesystem_name must be 3-63 lowercase letters, digits and single hyphens."
  }
}

variable "entra_administrator" {
  description = "Microsoft Entra ID administrator of the workspace and its SQL pools; use a group."
  type = object({
    login     = string
    object_id = string
    tenant_id = string
  })
}

variable "entra_authentication_only" {
  description = "Accept Entra ID logins only. Set false, together with sql_administrator, only for workloads that still need SQL logins."
  type        = bool
  default     = true
}

variable "sql_administrator" {
  description = <<-EOT
    SQL login administrator, for workspaces that cannot be Entra ID-only. The module generates
    the password and stores it as a secret (default name `<workspace>-sql-admin-password`) in the
    Key Vault given by key_vault_id; the identity running Terraform needs Key Vault Secrets
    Officer on that vault and network access to it.
  EOT
  type = object({
    login        = string
    key_vault_id = string
    secret_name  = optional(string)
  })
  default = null

  validation {
    condition     = (var.sql_administrator == null) == var.entra_authentication_only
    error_message = "Set sql_administrator only, and always, when entra_authentication_only is false."
  }
}

variable "managed_virtual_network_enabled" {
  description = "Run Spark pools and integration runtimes in a Synapse-managed virtual network. Cannot be changed after creation."
  type        = bool
  default     = true
}

variable "data_exfiltration_protection_enabled" {
  description = "Limit outbound traffic to managed private endpoints in approved tenants. Blocks public package feeds, and cannot be changed after creation."
  type        = bool
  default     = true

  validation {
    condition     = !var.data_exfiltration_protection_enabled || var.managed_virtual_network_enabled
    error_message = "data_exfiltration_protection_enabled needs managed_virtual_network_enabled."
  }
}

variable "linking_allowed_for_aad_tenant_ids" {
  description = "Other Entra tenants that managed private endpoints may reach when data exfiltration protection is on. The workspace's own tenant is always allowed."
  type        = list(string)
  default     = []
}

variable "firewall_rules" {
  description = "Public IP ranges allowed in: rule name => { start_ip_address, end_ip_address }. Any entry turns public network access on."
  type = map(object({
    start_ip_address = string
    end_ip_address   = string
  }))
  default = {}
}

variable "private_endpoints" {
  description = "Private endpoints keyed by sub-resource: Sql (dedicated pools), SqlOnDemand (serverless) and Dev (Studio and APIs)."
  type = map(object({
    subnet_id            = string
    private_dns_zone_ids = optional(list(string), [])
  }))
  default = {}

  validation {
    condition     = alltrue([for k in keys(var.private_endpoints) : contains(["Sql", "SqlOnDemand", "Dev"], k)])
    error_message = "private_endpoints keys must be Sql, SqlOnDemand or Dev."
  }
}

variable "private_endpoint_resource_group_name" {
  description = "Resource group for the private endpoints. Defaults to the workspace's resource group."
  type        = string
  default     = null
}

variable "sql_pools" {
  description = "Dedicated SQL pools keyed by name. storage_account_type is the backup redundancy: GRS (with geo-backup) or LRS."
  type = map(object({
    sku_name             = optional(string, "DW100c")
    collation            = optional(string, "SQL_Latin1_General_CP1_CI_AS")
    storage_account_type = optional(string, "GRS")
  }))
  default = {}

  validation {
    condition     = alltrue([for p in values(var.sql_pools) : contains(["GRS", "LRS"], p.storage_account_type)])
    error_message = "storage_account_type must be GRS or LRS."
  }
}

variable "role_assignments" {
  description = "Synapse RBAC grants on the workspace: any static key => { role_name, principal_id, principal_type }. Applied through the workspace's Dev endpoint, which Terraform must be able to reach."
  type = map(object({
    role_name      = string
    principal_id   = string
    principal_type = optional(string)
  }))
  default = {}
}

variable "managed_private_endpoints" {
  description = "Managed private endpoints from the workspace's managed network: name => { target_resource_id, subresource_name }. Approve each on the target resource."
  type = map(object({
    target_resource_id = string
    subresource_name   = string
  }))
  default = {}

  validation {
    condition     = length(var.managed_private_endpoints) == 0 || var.managed_virtual_network_enabled
    error_message = "managed_private_endpoints need managed_virtual_network_enabled."
  }
}

variable "log_analytics_workspace_id" {
  description = "Log Analytics workspace that receives audit logs and diagnostics."
  type        = string
}

variable "tags" {
  description = "Tags applied to every resource."
  type        = map(string)
  default     = {}
}
