variable "name" {
  description = "App Service plan name."
  type        = string
}

variable "resource_group_name" {
  description = "Resource group that holds the plan."
  type        = string
}

variable "location" {
  description = "Azure region. Must match the App Service Environment's region when one is used."
  type        = string
}

variable "os_type" {
  description = "Linux, Windows or WindowsContainer."
  type        = string
  default     = "Linux"

  validation {
    condition     = contains(["Linux", "Windows", "WindowsContainer"], var.os_type)
    error_message = "os_type must be Linux, Windows or WindowsContainer."
  }
}

variable "sku_name" {
  description = "Plan SKU, e.g. P1v3 (Premium v3), EP1 (Elastic Premium, Functions) or I1v2 (Isolated v2, App Service Environment v3)."
  type        = string
  default     = "P1v3"
}

variable "worker_count" {
  description = "Number of instances. Keep at least one per zone when zone balancing is on."
  type        = number
  default     = 3

  validation {
    condition     = var.worker_count >= 1 && floor(var.worker_count) == var.worker_count
    error_message = "worker_count must be a whole number of at least 1."
  }
}

variable "zone_balancing_enabled" {
  description = "Spread instances across availability zones. Needs a Premium v2-v4, Elastic Premium, Workflow Standard or Isolated v2 SKU and at least two instances."
  type        = bool
  default     = true

  validation {
    condition     = !var.zone_balancing_enabled || can(regex("^(P[0-9]+m?v[2-4]|EP[1-3]|WS[1-3]|I[1-6]m?v2)$", var.sku_name))
    error_message = "zone_balancing_enabled needs a Premium v2-v4, Elastic Premium, Workflow Standard or Isolated v2 sku_name. Set it to false for other SKUs."
  }

  validation {
    condition     = !var.zone_balancing_enabled || var.worker_count >= 2
    error_message = "zone_balancing_enabled needs worker_count of at least 2."
  }
}

variable "app_service_environment_id" {
  description = "App Service Environment v3 to place the plan in. Needs an Isolated v2 sku_name."
  type        = string
  default     = null
}

variable "per_site_scaling_enabled" {
  description = "Let each app in the plan scale to its own instance count."
  type        = bool
  default     = false
}

variable "maximum_elastic_worker_count" {
  description = "Upper limit for elastic scale-out. Elastic Premium plans, or Premium plans with premium_plan_auto_scale_enabled."
  type        = number
  default     = null
}

variable "premium_plan_auto_scale_enabled" {
  description = "Automatic (HTTP-driven) scaling on Premium v2-v4 plans."
  type        = bool
  default     = false
}

variable "log_analytics_workspace_id" {
  description = "Log Analytics workspace that receives the plan's metrics."
  type        = string
}

variable "tags" {
  description = "Tags applied to every resource."
  type        = map(string)
  default     = {}
}
