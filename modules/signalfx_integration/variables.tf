variable "name" {
  description = "Name of the integration as shown in Splunk Observability Cloud."
  type        = string
}

variable "enabled" {
  description = "Whether the integration collects data."
  type        = bool
  default     = true
}

variable "tenant_id" {
  description = "Microsoft Entra tenant ID of the subscriptions to monitor."
  type        = string

  validation {
    condition     = can(regex("^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$", var.tenant_id))
    error_message = "tenant_id must be a GUID."
  }
}

variable "client_id" {
  description = "Client (application) ID of the app registration Splunk signs in with."
  type        = string
}

variable "client_secret" {
  description = "Client secret of that app registration. Splunk only supports secret authentication for Azure; read it from Key Vault in the calling configuration and rotate it before it expires."
  type        = string
  sensitive   = true
}

variable "subscriptions" {
  description = "IDs of the Azure subscriptions to monitor."
  type        = set(string)

  validation {
    condition     = length(var.subscriptions) > 0 && alltrue([for s in var.subscriptions : can(regex("^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$", s))])
    error_message = "subscriptions must hold at least one subscription ID, each a bare GUID without the /subscriptions/ prefix."
  }
}

variable "services" {
  description = "Azure resource types to monitor, lowercase, e.g. microsoft.compute/virtualmachines. Splunk rejects types it does not support."
  type        = set(string)

  validation {
    condition     = alltrue([for s in var.services : s == lower(s)])
    error_message = "services entries must be lowercase."
  }
}

variable "additional_services" {
  description = "Further Azure resource types to sync that are outside Splunk's built-in list."
  type        = list(string)
  default     = []
}

variable "custom_namespaces_per_service" {
  description = "Extra metric namespaces to sync, keyed by service (resource type)."
  type        = map(set(string))
  default     = {}
}

variable "resource_filter_rules" {
  description = "Tag filters that limit which resources are synced, e.g. filter('azure_tag_environment', 'production')."
  type        = list(string)
  default     = []
}

variable "poll_rate" {
  description = "Seconds between polls of Azure Monitor (60-600). Lower is fresher but makes more Azure Monitor API calls."
  type        = number
  default     = 60

  validation {
    condition     = var.poll_rate >= 60 && var.poll_rate <= 600
    error_message = "poll_rate must be between 60 and 600 seconds."
  }
}

variable "environment" {
  description = "Azure cloud: azure or azure_us_government."
  type        = string
  default     = "azure"

  validation {
    condition     = contains(["azure", "azure_us_government"], var.environment)
    error_message = "environment must be azure or azure_us_government."
  }
}

variable "import_azure_monitor" {
  description = "Import Azure Monitor metrics. False imports resource metadata only."
  type        = bool
  default     = true
}

variable "sync_guest_os_namespaces" {
  description = "Also sync the guest OS metric namespaces that the Azure diagnostics extension writes for VMs."
  type        = bool
  default     = false
}

variable "use_batch_api" {
  description = "Collect with the Azure Monitor Metrics Batch API. Avoids throttling at high volume, but Azure charges for it."
  type        = bool
  default     = false
}

variable "named_token" {
  description = "Name of the Splunk org access token to ingest with. Null uses the default token."
  type        = string
  default     = null
}

variable "monitoring_role_assignment" {
  description = "Grant the app registration's service principal read access to metrics on every monitored subscription. Null if the role is assigned elsewhere."
  type = object({
    principal_object_id  = string
    role_definition_name = optional(string, "Monitoring Reader")
  })
  default = null
}
