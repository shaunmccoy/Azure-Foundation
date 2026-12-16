variable "name" {
  description = "Data factory name (3-63 letters, digits and hyphens, globally unique)."
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z0-9]([A-Za-z0-9-]{1,61})[A-Za-z0-9]$", var.name))
    error_message = "name must be 3-63 characters: letters, digits and hyphens, not starting or ending with a hyphen."
  }
}

variable "resource_group_name" {
  description = "Resource group that holds the data factory."
  type        = string
}

variable "location" {
  description = "Azure region."
  type        = string
}

variable "public_network_access_enabled" {
  description = "Allow the public endpoint (self-hosted integration runtime registration and Studio access without private link). Leave false and use private_endpoints."
  type        = bool
  default     = false
}

variable "managed_virtual_network_enabled" {
  description = "Create the factory's managed virtual network and an Azure integration runtime inside it. Cannot be changed after creation."
  type        = bool
  default     = true
}

variable "managed_integration_runtime_name" {
  description = "Name of the Azure integration runtime placed in the managed virtual network. The default takes over the factory's built-in AutoResolve runtime, so pipelines use the managed network without naming a runtime."
  type        = string
  default     = "AutoResolveIntegrationRuntime"
}

variable "managed_private_endpoints" {
  description = "Managed private endpoints from the managed virtual network to data stores: name => { target_resource_id, subresource_name, fqdns }. Approve each on the target resource."
  type = map(object({
    target_resource_id = string
    subresource_name   = optional(string)
    fqdns              = optional(list(string))
  }))
  default = {}

  validation {
    condition     = length(var.managed_private_endpoints) == 0 || var.managed_virtual_network_enabled
    error_message = "managed_private_endpoints need managed_virtual_network_enabled."
  }
}

variable "identity_ids" {
  description = "User-assigned identities to attach in addition to the system-assigned identity."
  type        = list(string)
  default     = []
}

variable "azure_devops_repo" {
  description = "Azure Repos Git integration. Null leaves the factory in live mode or to github_repo."
  type = object({
    account_name       = string
    project_name       = string
    repository_name    = string
    tenant_id          = string
    branch_name        = optional(string, "main")
    root_folder        = optional(string, "/")
    publishing_enabled = optional(bool, true)
  })
  default = null

  validation {
    condition     = var.azure_devops_repo == null || var.github_repo == null
    error_message = "Set azure_devops_repo or github_repo, not both."
  }
}

variable "github_repo" {
  description = "GitHub integration. Set git_url for GitHub Enterprise Server. Null leaves the factory in live mode or to azure_devops_repo."
  type = object({
    account_name       = string
    repository_name    = string
    git_url            = optional(string)
    branch_name        = optional(string, "main")
    root_folder        = optional(string, "/")
    publishing_enabled = optional(bool, true)
  })
  default = null
}

variable "global_parameters" {
  description = "Global parameters: name => { type, value }. type is Array, Bool, Float, Int, Object or String; encode Array and Object values with jsonencode()."
  type = map(object({
    type  = string
    value = string
  }))
  default = {}

  validation {
    condition     = alltrue([for p in values(var.global_parameters) : contains(["Array", "Bool", "Float", "Int", "Object", "String"], p.type)])
    error_message = "A global parameter type must be Array, Bool, Float, Int, Object or String."
  }
}

variable "private_endpoints" {
  description = "Private endpoints keyed by sub-resource: dataFactory (service and self-hosted runtime traffic) and portal (Studio)."
  type = map(object({
    subnet_id            = string
    private_dns_zone_ids = optional(list(string), [])
  }))
  default = {}

  validation {
    condition     = alltrue([for k in keys(var.private_endpoints) : contains(["dataFactory", "portal"], k)])
    error_message = "private_endpoints keys must be dataFactory or portal."
  }
}

variable "private_endpoint_resource_group_name" {
  description = "Resource group for the private endpoints. Defaults to the factory's resource group."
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
