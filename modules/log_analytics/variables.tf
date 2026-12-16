variable "name" {
  description = "Log Analytics workspace name."
  type        = string
}

variable "resource_group_name" {
  description = "Resource group that holds the workspace."
  type        = string
}

variable "location" {
  description = "Azure region."
  type        = string
}

variable "sku" {
  description = "PerGB2018 (pay-as-you-go) or CapacityReservation (commitment tier; set reservation_capacity_in_gb_per_day)."
  type        = string
  default     = "PerGB2018"

  validation {
    condition     = contains(["PerGB2018", "CapacityReservation"], var.sku)
    error_message = "sku must be PerGB2018 or CapacityReservation. The older Free, Standard, Premium, PerNode and Standalone tiers cannot be chosen for new workspaces."
  }
}

variable "reservation_capacity_in_gb_per_day" {
  description = "Commitment tier in GB per day (100, 200, 300, 400, 500, 1000, 2000, 5000, ...). Required when sku is CapacityReservation."
  type        = number
  default     = null

  validation {
    condition     = (var.sku == "CapacityReservation") == (var.reservation_capacity_in_gb_per_day != null)
    error_message = "Set reservation_capacity_in_gb_per_day only (and always) when sku is CapacityReservation."
  }
}

variable "retention_in_days" {
  description = "Interactive retention, 30-730 days."
  type        = number
  default     = 365

  validation {
    condition     = var.retention_in_days >= 30 && var.retention_in_days <= 730
    error_message = "retention_in_days must be between 30 and 730."
  }
}

variable "daily_quota_gb" {
  description = "Daily ingestion cap in GB. -1 means no cap."
  type        = number
  default     = -1
}

variable "sentinel_enabled" {
  description = "Onboard the workspace to Microsoft Sentinel."
  type        = bool
  default     = true
}

variable "solutions" {
  description = <<-EOT
    Log Analytics solutions keyed by solution name, e.g.
    SQLVulnerabilityAssessment = { product = "OMSGallery/SQLVulnerabilityAssessment" }.
    Most gallery solutions are superseded by Azure Monitor insights and data collection rules;
    add one only when a service still asks for it.
  EOT
  type = map(object({
    product   = string
    publisher = optional(string, "Microsoft")
  }))
  default = {}
}

variable "tags" {
  description = "Tags applied to every resource."
  type        = map(string)
  default     = {}
}
