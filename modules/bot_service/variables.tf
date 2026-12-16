variable "name" {
  description = "Bot resource name (the bot handle, globally unique)."
  type        = string
}

variable "resource_group_name" {
  description = "Resource group that holds the bot."
  type        = string
}

variable "location" {
  description = "\"global\", or a region for a regional (data-residency) bot such as westeurope."
  type        = string
  default     = "global"
}

variable "sku" {
  description = "F0 (free, no SLA) or S1."
  type        = string
  default     = "S1"

  validation {
    condition     = contains(["F0", "S1"], var.sku)
    error_message = "sku must be F0 or S1."
  }
}

variable "display_name" {
  description = "Name shown to users in channels. Defaults to name."
  type        = string
  default     = null
}

variable "endpoint" {
  description = "HTTPS messaging endpoint of the bot application, e.g. https://example-bot.example.com/api/messages."
  type        = string
  default     = null

  validation {
    condition     = var.endpoint == null ? true : startswith(var.endpoint, "https://")
    error_message = "endpoint must be an https:// URL."
  }
}

variable "microsoft_app_type" {
  description = "Identity the bot authenticates with: UserAssignedMSI (no secret to manage) or SingleTenant (app registration). Multi-tenant bots can no longer be created."
  type        = string
  default     = "UserAssignedMSI"

  validation {
    condition     = contains(["UserAssignedMSI", "SingleTenant"], var.microsoft_app_type)
    error_message = "microsoft_app_type must be UserAssignedMSI or SingleTenant."
  }
}

variable "microsoft_app_id" {
  description = "Client ID of the user-assigned identity (UserAssignedMSI) or of the app registration (SingleTenant)."
  type        = string
}

variable "microsoft_app_tenant_id" {
  description = "Microsoft Entra tenant ID of the identity or app registration."
  type        = string
}

variable "microsoft_app_msi_id" {
  description = "Resource ID of the user-assigned identity. Required for UserAssignedMSI."
  type        = string
  default     = null

  validation {
    condition     = (var.microsoft_app_type == "UserAssignedMSI") == (var.microsoft_app_msi_id != null)
    error_message = "microsoft_app_msi_id is required for UserAssignedMSI and must be omitted for SingleTenant."
  }
}

variable "streaming_endpoint_enabled" {
  description = "Enable the streaming (WebSocket) endpoint used by the Direct Line App Service extension."
  type        = bool
  default     = false
}

variable "local_authentication_enabled" {
  description = "Allow channel secrets and keys (e.g. Direct Line secrets) in addition to Entra ID. Leave false where the channels in use allow it."
  type        = bool
  default     = false
}

variable "public_network_access_enabled" {
  description = "Reach the bot over the public Bot Service endpoints. Channels such as Microsoft Teams need this; with false, only private endpoints and the Direct Line App Service extension work."
  type        = bool
  default     = false
}

variable "private_endpoints" {
  description = "Private endpoints keyed by sub-resource: Bot (privatelink.directline.botframework.com) and Token (privatelink.token.botframework.com)."
  type = map(object({
    subnet_id            = string
    private_dns_zone_ids = optional(list(string), [])
  }))
  default = {}

  validation {
    condition     = alltrue([for k in keys(var.private_endpoints) : contains(["Bot", "Token"], k)])
    error_message = "private_endpoints keys must be Bot or Token."
  }
}

variable "private_endpoint_location" {
  description = "Region for the private endpoints (the subnet's region). Required with private_endpoints, because the bot itself is usually global."
  type        = string
  default     = null

  validation {
    condition     = length(var.private_endpoints) == 0 || var.private_endpoint_location != null
    error_message = "private_endpoint_location is required when private_endpoints is set."
  }
}

variable "private_endpoint_resource_group_name" {
  description = "Resource group for the private endpoints. Defaults to the bot's resource group."
  type        = string
  default     = null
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
