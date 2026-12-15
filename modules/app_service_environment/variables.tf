variable "name" {
  description = "App Service Environment name (globally unique, becomes <name>.appserviceenvironment.net)."
  type        = string
}

variable "resource_group_name" {
  description = "Resource group that holds the environment."
  type        = string
}

variable "subnet_id" {
  description = "Dedicated subnet, delegated to Microsoft.Web/hostingEnvironments (a /24 is recommended). The environment takes its region from this subnet's virtual network."
  type        = string
}

variable "internal_load_balancing_mode" {
  description = "\"Web, Publishing\" puts the apps behind an internal load balancer (ILB); \"None\" gives the environment a public inbound address."
  type        = string
  default     = "Web, Publishing"

  validation {
    condition     = contains(["Web, Publishing", "None"], var.internal_load_balancing_mode)
    error_message = "internal_load_balancing_mode must be \"Web, Publishing\" or \"None\"."
  }
}

variable "zone_redundant" {
  description = "Spread the environment across availability zones. Cannot be changed after creation."
  type        = bool
  default     = true
}

variable "dedicated_host_count" {
  description = "Deploy onto this many dedicated hosts (2) instead of zones. Needs zone_redundant = false."
  type        = number
  default     = null

  validation {
    condition     = var.dedicated_host_count == null || !var.zone_redundant
    error_message = "dedicated_host_count cannot be combined with zone_redundant; set zone_redundant = false."
  }
}

variable "allow_new_private_endpoint_connections" {
  description = "Allow private endpoints to be created on apps in the environment."
  type        = bool
  default     = false
}

variable "cluster_settings" {
  description = "Extra or overriding cluster settings (name => value), merged over the module's defaults: TLS 1.0/1.1 disabled and internal encryption on."
  type        = map(string)
  default     = {}
}

variable "log_analytics_workspace_id" {
  description = "Log Analytics workspace that receives the environment's platform logs."
  type        = string
}

variable "tags" {
  description = "Tags applied to every resource."
  type        = map(string)
  default     = {}
}
