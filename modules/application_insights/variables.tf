variable "name" {
  description = "Application Insights component name."
  type        = string
}

variable "resource_group_name" {
  description = "Resource group that holds the component."
  type        = string
}

variable "location" {
  description = "Azure region."
  type        = string
}

variable "log_analytics_workspace_id" {
  description = "Log Analytics workspace that stores the telemetry. Classic (non-workspace) components were retired in February 2024."
  type        = string
}

variable "application_type" {
  description = "Kind of application being monitored: web, java, Node.JS, ios, phone, store, MobileCenter or other."
  type        = string
  default     = "web"

  validation {
    condition     = contains(["web", "java", "Node.JS", "ios", "phone", "store", "MobileCenter", "other"], var.application_type)
    error_message = "application_type must be one of web, java, Node.JS, ios, phone, store, MobileCenter, other."
  }
}

variable "retention_in_days" {
  description = "Days telemetry is kept: 30, 60, 90, 120, 180, 270, 365, 550 or 730."
  type        = number
  default     = 90

  validation {
    condition     = contains([30, 60, 90, 120, 180, 270, 365, 550, 730], var.retention_in_days)
    error_message = "retention_in_days must be one of 30, 60, 90, 120, 180, 270, 365, 550, 730."
  }
}

variable "sampling_percentage" {
  description = "Share of telemetry kept at ingestion. Prefer sampling in the application SDK and leave this at 100."
  type        = number
  default     = 100

  validation {
    condition     = var.sampling_percentage > 0 && var.sampling_percentage <= 100
    error_message = "sampling_percentage must be greater than 0 and at most 100."
  }
}

variable "daily_data_cap_in_gb" {
  description = "Daily ingestion cap in GB. Null leaves the platform default. Telemetry beyond the cap is dropped."
  type        = number
  default     = null
}

variable "ip_masking_enabled" {
  description = "Store client IP addresses as 0.0.0.0. Turn off only when the addresses are needed and may be kept."
  type        = bool
  default     = true
}

variable "local_authentication_enabled" {
  description = "Accept telemetry authenticated by instrumentation key alone. Leave false: senders then need Entra ID and the Monitoring Metrics Publisher role."
  type        = bool
  default     = false
}

variable "internet_ingestion_enabled" {
  description = "Accept telemetry from outside the Azure Monitor private link scope."
  type        = bool
  default     = false
}

variable "internet_query_enabled" {
  description = "Allow queries from outside the Azure Monitor private link scope."
  type        = bool
  default     = false
}

variable "private_link_scope" {
  description = "Existing Azure Monitor private link scope (AMPLS) to add the component to. Required unless both internet_* inputs are true."
  type = object({
    name                = string
    resource_group_name = string
  })
  default = null

  validation {
    condition     = var.private_link_scope != null || (var.internet_ingestion_enabled && var.internet_query_enabled)
    error_message = "Without private_link_scope the component is only reachable over the internet: set internet_ingestion_enabled and internet_query_enabled to true, or pass private_link_scope."
  }
}

variable "role_assignments" {
  description = "Azure RBAC grants on the component: any static key => { principal_id, role_definition_name }. Senders need Monitoring Metrics Publisher."
  type = map(object({
    principal_id         = string
    role_definition_name = string
  }))
  default = {}
}

variable "tags" {
  description = "Tags applied to every resource."
  type        = map(string)
  default     = {}
}
