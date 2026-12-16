variable "name" {
  description = "Cosmos DB account name (3-44 lowercase letters, digits and hyphens, globally unique)."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9-]{1,42}[a-z0-9]$", var.name))
    error_message = "name must be 3-44 characters: lowercase letters, digits and hyphens, not starting or ending with a hyphen."
  }
}

variable "resource_group_name" {
  description = "Resource group that holds the account."
  type        = string
}

variable "location" {
  description = "Azure region of the write replica (failover priority 0)."
  type        = string
}

variable "kind" {
  description = "API kind: GlobalDocumentDB (NoSQL, also used for Gremlin, Cassandra and Table) or MongoDB."
  type        = string
  default     = "GlobalDocumentDB"

  validation {
    condition     = contains(["GlobalDocumentDB", "MongoDB"], var.kind)
    error_message = "kind must be GlobalDocumentDB or MongoDB."
  }
}

variable "capabilities" {
  description = "Account capabilities, e.g. [\"EnableServerless\"]. Most cannot be removed once set."
  type        = list(string)
  default     = []
}

variable "zone_redundant" {
  description = "Spread the replica in `location` across availability zones. Set false in regions without zones."
  type        = bool
  default     = true
}

variable "failover_locations" {
  description = "Additional replica regions in failover order: the first entry gets failover priority 1."
  type = list(object({
    location       = string
    zone_redundant = optional(bool, true)
  }))
  default = []

  validation {
    condition     = length(distinct([for l in var.failover_locations : l.location])) == length(var.failover_locations) && !contains([for l in var.failover_locations : l.location], var.location)
    error_message = "failover_locations must be distinct regions that differ from location."
  }
}

variable "automatic_failover_enabled" {
  description = "Fail over to the next region automatically when the write region is unavailable."
  type        = bool
  default     = true
}

variable "multiple_write_locations_enabled" {
  description = "Accept writes in every region. Not available with Strong consistency."
  type        = bool
  default     = false

  validation {
    condition     = !var.multiple_write_locations_enabled || var.consistency_policy.level != "Strong"
    error_message = "Strong consistency is not available on accounts with multiple write locations."
  }
}

variable "consistency_policy" {
  description = "Default consistency level. The staleness bounds apply to BoundedStaleness only; accounts with more than one region need at least 300 seconds and 100000 operations."
  type = object({
    level                   = optional(string, "Session")
    max_interval_in_seconds = optional(number, 300)
    max_staleness_prefix    = optional(number, 100000)
  })
  default = {}

  validation {
    condition     = contains(["Strong", "BoundedStaleness", "Session", "ConsistentPrefix", "Eventual"], var.consistency_policy.level)
    error_message = "consistency_policy.level must be Strong, BoundedStaleness, Session, ConsistentPrefix or Eventual."
  }

  validation {
    condition = var.consistency_policy.level != "BoundedStaleness" || length(var.failover_locations) == 0 || (
      var.consistency_policy.max_interval_in_seconds >= 300 && var.consistency_policy.max_staleness_prefix >= 100000
    )
    error_message = "BoundedStaleness on a multi-region account needs max_interval_in_seconds >= 300 and max_staleness_prefix >= 100000."
  }
}

variable "free_tier_enabled" {
  description = "Use the subscription's single free-tier account. Cannot be changed after creation."
  type        = bool
  default     = false
}

variable "total_throughput_limit" {
  description = "Cap on the total RU/s provisioned across the account. Null sets no cap."
  type        = number
  default     = null
}

variable "local_authentication_enabled" {
  description = "Allow account keys and resource tokens on the data plane. Leave false; grant Entra ID principals access with sql_role_assignments."
  type        = bool
  default     = false
}

variable "backup" {
  description = "Backup policy. Continuous gives point-in-time restore; Periodic uses interval_in_minutes, retention_in_hours and storage_redundancy."
  type = object({
    type                = optional(string, "Continuous")
    tier                = optional(string, "Continuous7Days")
    interval_in_minutes = optional(number)
    retention_in_hours  = optional(number)
    storage_redundancy  = optional(string)
  })
  default = {}

  validation {
    condition     = contains(["Continuous", "Periodic"], var.backup.type)
    error_message = "backup.type must be Continuous or Periodic."
  }
}

variable "ip_range_filter" {
  description = "Public IPs or CIDR ranges allowed through the firewall. Any entry turns public network access on."
  type        = set(string)
  default     = []
}

variable "virtual_network_subnet_ids" {
  description = "Subnets allowed through the firewall by service endpoint. Any entry turns public network access on."
  type        = list(string)
  default     = []
}

variable "network_acl_bypass_for_azure_services" {
  description = "Let trusted Azure services (for example Synapse Link) through the firewall."
  type        = bool
  default     = false
}

variable "private_endpoint" {
  description = "Private endpoint for the account. subresource_name defaults to Sql, or MongoDB for kind MongoDB. Null creates none."
  type = object({
    subnet_id            = string
    private_dns_zone_ids = optional(list(string), [])
    subresource_name     = optional(string)
  })
  default = null
}

variable "private_endpoint_resource_group_name" {
  description = "Resource group for the private endpoint. Defaults to the account's resource group."
  type        = string
  default     = null
}

variable "sql_databases" {
  description = <<-EOT
    NoSQL databases keyed by name, each with containers keyed by name. Set either `throughput`
    (manual RU/s) or `autoscale_max_throughput` at the database (shared) or container level;
    set neither on serverless accounts.
  EOT
  type = map(object({
    throughput               = optional(number)
    autoscale_max_throughput = optional(number)
    containers = optional(map(object({
      partition_key_paths      = list(string)
      partition_key_kind       = optional(string, "Hash")
      throughput               = optional(number)
      autoscale_max_throughput = optional(number)
      default_ttl              = optional(number)
      unique_keys              = optional(list(list(string)), [])
      included_paths           = optional(list(string), ["/*"])
      excluded_paths           = optional(list(string), ["/\"_etag\"/?"])
    })), {})
  }))
  default = {}

  validation {
    condition = alltrue(flatten([
      for db in values(var.sql_databases) : [
        db.throughput == null || db.autoscale_max_throughput == null,
        [for c in values(db.containers) : c.throughput == null || c.autoscale_max_throughput == null],
      ]
    ]))
    error_message = "Set throughput or autoscale_max_throughput, not both, on a database or container."
  }

  validation {
    condition     = alltrue(flatten([for db in values(var.sql_databases) : [for c in values(db.containers) : length(c.partition_key_paths) > 0]]))
    error_message = "Every container needs at least one partition key path."
  }
}

variable "sql_role_assignments" {
  description = "Data-plane RBAC grants: any static key => { principal_id, role (Reader or Contributor), database }. Omit database to grant on the whole account."
  type = map(object({
    principal_id = string
    role         = optional(string, "Contributor")
    database     = optional(string)
  }))
  default = {}

  validation {
    condition     = alltrue([for a in values(var.sql_role_assignments) : contains(["Reader", "Contributor"], a.role)])
    error_message = "role must be Reader or Contributor."
  }
}

variable "log_analytics_workspace_id" {
  description = "Log Analytics workspace that receives diagnostics."
  type        = string
}

variable "tags" {
  description = "Tags applied to every resource."
  type        = map(string)
  default     = {}
}
