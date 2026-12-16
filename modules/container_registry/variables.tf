variable "name" {
  description = "Container registry name (5-50 letters and digits, globally unique, becomes <name>.azurecr.io)."
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z0-9]{5,50}$", var.name))
    error_message = "name must be 5-50 letters and digits."
  }
}

variable "resource_group_name" {
  description = "Resource group that holds the registry."
  type        = string
}

variable "location" {
  description = "Azure region."
  type        = string
}

variable "sku" {
  description = "Basic, Standard or Premium. Only Premium supports private endpoints, zone redundancy and geo-replication."
  type        = string
  default     = "Premium"

  validation {
    condition     = contains(["Basic", "Standard", "Premium"], var.sku)
    error_message = "sku must be Basic, Standard or Premium."
  }
}

variable "zone_redundancy_enabled" {
  description = "Spread the registry across availability zones (Premium only; ignored for other SKUs). Set false in regions without zones."
  type        = bool
  default     = true
}

variable "georeplications" {
  description = "Replica regions keyed by Azure region name (e.g. eastus2). Premium only."
  type = map(object({
    zone_redundancy_enabled         = optional(bool, true)
    global_endpoint_routing_enabled = optional(bool, true)
  }))
  default = {}

  validation {
    condition     = length(var.georeplications) == 0 || var.sku == "Premium"
    error_message = "georeplications needs the Premium SKU."
  }

  validation {
    condition     = alltrue([for location in keys(var.georeplications) : can(regex("^[a-z0-9]+$", location)) && location != var.location])
    error_message = "georeplications keys must be lowercase region names without spaces, and differ from location."
  }
}

variable "public_network_access_enabled" {
  description = "Expose the registry's public endpoint. Leave false and use private_endpoint; Basic and Standard have no private endpoints, so they need true."
  type        = bool
  default     = false

  validation {
    condition     = var.sku == "Premium" || var.public_network_access_enabled
    error_message = "Basic and Standard registries are reachable only over the public endpoint. Use Premium, or set public_network_access_enabled = true to accept that."
  }
}

variable "private_endpoint" {
  description = "Private endpoint for the registry (Premium only). `private_dns_zone_ids` takes the privatelink.azurecr.io zone; empty leaves DNS to you."
  type = object({
    subnet_id            = string
    private_dns_zone_ids = optional(list(string), [])
    resource_group_name  = optional(string)
  })
  default = null

  validation {
    condition     = var.private_endpoint == null || var.sku == "Premium"
    error_message = "private_endpoint needs the Premium SKU."
  }
}

variable "data_endpoint_enabled" {
  description = "Dedicated data endpoints (<name>.<region>.data.azurecr.io), so client firewalls can allow this registry only. Premium only."
  type        = bool
  default     = false

  validation {
    condition     = !var.data_endpoint_enabled || var.sku == "Premium"
    error_message = "data_endpoint_enabled needs the Premium SKU."
  }
}

variable "role_assignments" {
  description = "Azure RBAC grants on the registry: any static key => { principal_id, role_definition_name }, e.g. AcrPull or AcrPush."
  type = map(object({
    principal_id         = string
    role_definition_name = string
    principal_type       = optional(string)
  }))
  default = {}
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
