variable "name" {
  description = "Automation account name (6-50 characters)."
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z][A-Za-z0-9-]{4,48}[A-Za-z0-9]$", var.name))
    error_message = "name must be 6-50 characters: letters, digits and hyphens, starting with a letter and ending with a letter or digit."
  }
}

variable "resource_group_name" {
  description = "Resource group that holds the Automation account."
  type        = string
}

variable "location" {
  description = "Azure region."
  type        = string
}

variable "identity_ids" {
  description = "User-assigned managed identities to attach in addition to the system-assigned identity."
  type        = list(string)
  default     = []
}

variable "local_authentication_enabled" {
  description = "Allow key-based authentication (registration keys, webhooks signed with keys). Leave false; use Entra ID."
  type        = bool
  default     = false
}

variable "public_network_access_enabled" {
  description = "Expose the account's webhook and hybrid worker endpoints publicly. Leave false and use private_endpoints."
  type        = bool
  default     = false
}

variable "private_endpoints" {
  description = "Private endpoints keyed by sub-resource: Webhook (start runbooks) and DSCAndHybridWorker (hybrid worker job runtime)."
  type = map(object({
    subnet_id            = string
    private_dns_zone_ids = optional(list(string), [])
  }))
  default = {}

  validation {
    condition     = alltrue([for k in keys(var.private_endpoints) : contains(["Webhook", "DSCAndHybridWorker"], k)])
    error_message = "private_endpoints keys must be Webhook or DSCAndHybridWorker."
  }
}

variable "private_endpoint_resource_group_name" {
  description = "Resource group for the private endpoints. Defaults to the account's resource group."
  type        = string
  default     = null
}

variable "hybrid_worker_group_names" {
  description = "Hybrid runbook worker groups to create. Machines join a group with the Hybrid Worker VM extension, outside this module."
  type        = set(string)
  default     = []
}

variable "runbooks" {
  description = <<-EOT
    Runbooks keyed by name. `content` is the script source, e.g. file("$${path.module}/runbooks/cleanup.ps1").
    `run_on` names a hybrid worker group; null runs in the Azure sandbox.
    `schedules` are keyed by a short name; the schedule is created as "<runbook>-<key>".
    `parameters` keys must be lowercase.
  EOT
  type = map(object({
    runbook_type             = string
    content                  = string
    description              = optional(string)
    runtime_environment_name = optional(string)
    log_verbose              = optional(bool, false)
    log_progress             = optional(bool, true)
    run_on                   = optional(string)
    schedules = optional(map(object({
      frequency   = string
      interval    = optional(number)
      start_time  = optional(string)
      expiry_time = optional(string)
      timezone    = optional(string)
      week_days   = optional(list(string))
      month_days  = optional(list(number))
      monthly_occurrence = optional(object({
        day        = string
        occurrence = number
      }))
      description = optional(string)
      parameters  = optional(map(string), {})
    })), {})
  }))
  default = {}

  validation {
    condition = alltrue([for r in values(var.runbooks) : contains(
      ["PowerShell", "PowerShell72", "PowerShellWorkflow", "Python3", "Python2", "Script", "Graph", "GraphPowerShell", "GraphPowerShellWorkflow"],
      r.runbook_type
    )])
    error_message = "runbook_type must be PowerShell, PowerShell72, PowerShellWorkflow, Python3, Python2, Script, Graph, GraphPowerShell or GraphPowerShellWorkflow."
  }

  validation {
    condition     = alltrue(flatten([for r in values(var.runbooks) : [for s in values(r.schedules) : contains(["OneTime", "Hour", "Day", "Week", "Month"], s.frequency)]]))
    error_message = "A schedule's frequency must be OneTime, Hour, Day, Week or Month."
  }

  validation {
    condition     = alltrue(flatten([for r in values(var.runbooks) : [for s in values(r.schedules) : [for k in keys(s.parameters) : k == lower(k)]]]))
    error_message = "Schedule parameter names must be lowercase; Azure Automation stores them that way."
  }
}

variable "log_analytics_workspace_id" {
  description = "Log Analytics workspace that receives job logs, job streams and metrics."
  type        = string
}

variable "tags" {
  description = "Tags applied to every resource."
  type        = map(string)
  default     = {}
}
