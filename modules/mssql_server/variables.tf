variable "name" {
  description = "SQL logical server name (1-63 lowercase letters, digits and hyphens, globally unique)."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?$", var.name))
    error_message = "name must be 1-63 characters: lowercase letters, digits and hyphens, not starting or ending with a hyphen."
  }
}

variable "resource_group_name" {
  description = "Resource group that holds the server and its databases."
  type        = string
}

variable "location" {
  description = "Azure region."
  type        = string
}

variable "server_version" {
  description = "SQL logical server version."
  type        = string
  default     = "12.0"
}

variable "entra_administrator" {
  description = "Microsoft Entra ID administrator of the server; use a group. tenant_id defaults to the subscription's tenant."
  type = object({
    login_username = string
    object_id      = string
    tenant_id      = optional(string)
  })
}

variable "entra_authentication_only" {
  description = "Accept Entra ID logins only. Set false, together with sql_administrator, only for applications that still need SQL logins."
  type        = bool
  default     = true
}

variable "sql_administrator" {
  description = <<-EOT
    SQL login administrator, for servers that cannot be Entra ID-only. The module generates the
    password and stores it as a secret (default name `<server>-sql-admin-password`) in the Key
    Vault given by key_vault_id; the identity running Terraform needs Key Vault Secrets Officer
    on that vault and network access to it.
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

variable "connection_policy" {
  description = "Default, Proxy or Redirect. Redirect needs ports 11000-11999 open from clients to the server."
  type        = string
  default     = "Default"

  validation {
    condition     = contains(["Default", "Proxy", "Redirect"], var.connection_policy)
    error_message = "connection_policy must be Default, Proxy or Redirect."
  }
}

variable "firewall_rules" {
  description = "Public IP ranges allowed in: rule name => { start_ip_address, end_ip_address }. Any entry turns public network access on. 0.0.0.0-0.0.0.0 admits every Azure service in every tenant; avoid it."
  type = map(object({
    start_ip_address = string
    end_ip_address   = string
  }))
  default = {}
}

variable "virtual_network_subnet_ids" {
  description = "Subnets allowed in by service endpoint: rule name => subnet ID. Any entry turns public network access on."
  type        = map(string)
  default     = {}
}

variable "outbound_network_restriction_enabled" {
  description = "Block outbound connections from the server (exports, external tables, auditing to storage) except to allowed FQDNs."
  type        = bool
  default     = false
}

variable "private_endpoint" {
  description = "Private endpoint for the server (sub-resource sqlServer). Null creates none."
  type = object({
    subnet_id            = string
    private_dns_zone_ids = optional(list(string), [])
  })
  default = null
}

variable "private_endpoint_resource_group_name" {
  description = "Resource group for the private endpoint. Defaults to the server's resource group."
  type        = string
  default     = null
}

variable "defender_enabled" {
  description = "Turn on Microsoft Defender for SQL (advanced threat protection) for the server."
  type        = bool
  default     = true
}

variable "databases" {
  description = <<-EOT
    Databases keyed by name. `sku_name` is for example S0, GP_S_Gen5_2, GP_Gen5_2, BC_Gen5_4,
    HS_Gen5_2 or ElasticPool (with elastic_pool_id). `zone_redundant` defaults to true for
    Premium, Business Critical and General Purpose Gen5 SKUs and false otherwise; set it
    explicitly in regions without zone support and for Hyperscale. `storage_account_type` is the
    backup redundancy (Geo, GeoZone, Zone or Local).
  EOT
  type = map(object({
    sku_name                    = string
    collation                   = optional(string, "SQL_Latin1_General_CP1_CI_AS")
    max_size_gb                 = optional(number)
    zone_redundant              = optional(bool)
    storage_account_type        = optional(string, "Geo")
    license_type                = optional(string)
    elastic_pool_id             = optional(string)
    min_capacity                = optional(number)
    auto_pause_delay_in_minutes = optional(number)
    short_term_retention_days   = optional(number, 7)
    long_term_retention = optional(object({
      weekly_retention  = optional(string)
      monthly_retention = optional(string)
      yearly_retention  = optional(string)
      week_of_year      = optional(number)
    }))
  }))
  default = {}

  validation {
    condition     = alltrue([for db in values(var.databases) : !startswith(db.sku_name, "DW")])
    error_message = "Dedicated SQL pools (DW SKUs) are not supported here; use modules/synapse_workspace."
  }

  validation {
    condition     = alltrue([for db in values(var.databases) : (db.sku_name == "ElasticPool") == (db.elastic_pool_id != null)])
    error_message = "Use sku_name \"ElasticPool\" together with elastic_pool_id, and neither otherwise."
  }

  validation {
    condition     = alltrue([for db in values(var.databases) : contains(["Geo", "GeoZone", "Zone", "Local"], db.storage_account_type)])
    error_message = "storage_account_type must be Geo, GeoZone, Zone or Local."
  }

  validation {
    condition     = alltrue([for db in values(var.databases) : db.short_term_retention_days >= 1 && db.short_term_retention_days <= 35])
    error_message = "short_term_retention_days must be between 1 and 35."
  }
}

variable "database_log_categories" {
  description = "Diagnostic log categories sent to Log Analytics for each database. Audit events are left out on purpose: server auditing already delivers them for every database."
  type        = list(string)
  default = [
    "SQLInsights",
    "AutomaticTuning",
    "QueryStoreRuntimeStatistics",
    "QueryStoreWaitStatistics",
    "Errors",
    "DatabaseWaitStatistics",
    "Timeouts",
    "Blocks",
    "Deadlocks",
  ]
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
