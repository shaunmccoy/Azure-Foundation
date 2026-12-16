variable "name" {
  description = "Databricks workspace name (3-64 letters, digits, hyphens and underscores)."
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z0-9_-]{3,64}$", var.name))
    error_message = "name must be 3-64 letters, digits, hyphens and underscores."
  }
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
  description = "premium or standard. Private link, diagnostic logs, the storage firewall and infrastructure encryption all need premium."
  type        = string
  default     = "premium"

  validation {
    condition     = contains(["premium", "standard"], var.sku)
    error_message = "sku must be premium or standard."
  }

  validation {
    condition     = var.sku == "premium" || (var.public_network_access_enabled && !var.default_storage_firewall_enabled && !var.infrastructure_encryption_enabled)
    error_message = "The standard SKU needs public_network_access_enabled = true and cannot use default_storage_firewall_enabled or infrastructure_encryption_enabled."
  }
}

variable "managed_resource_group_name" {
  description = "Name for the resource group Databricks manages. Null lets Azure generate one."
  type        = string
  default     = null
}

variable "virtual_network_id" {
  description = "Virtual network the workspace's clusters are injected into."
  type        = string
}

variable "public_subnet_name" {
  description = "Host subnet in virtual_network_id, delegated to Microsoft.Databricks/workspaces. No public IPs are placed in it."
  type        = string
}

variable "private_subnet_name" {
  description = "Container subnet in virtual_network_id, delegated to Microsoft.Databricks/workspaces."
  type        = string
}

variable "public_subnet_network_security_group_association_id" {
  description = "ID of the host subnet's network security group association. Databricks refuses subnets without one."
  type        = string
}

variable "private_subnet_network_security_group_association_id" {
  description = "ID of the container subnet's network security group association."
  type        = string
}

variable "public_network_access_enabled" {
  description = "Allow the workspace UI and APIs over the internet. Leave false and add front-end private endpoints."
  type        = bool
  default     = false
}

variable "network_security_group_rules_required" {
  description = "AllRules, NoAzureDatabricksRules or NoAzureServiceRules. Null picks NoAzureDatabricksRules for a private workspace (back-end private link) and AllRules otherwise."
  type        = string
  default     = null

  validation {
    condition     = contains(["AllRules", "NoAzureDatabricksRules", "NoAzureServiceRules"], coalesce(var.network_security_group_rules_required, "AllRules"))
    error_message = "network_security_group_rules_required must be AllRules, NoAzureDatabricksRules or NoAzureServiceRules."
  }

  validation {
    condition     = var.public_network_access_enabled || coalesce(var.network_security_group_rules_required, "NoAzureDatabricksRules") == "NoAzureDatabricksRules"
    error_message = "A workspace without public network access must use NoAzureDatabricksRules."
  }
}

variable "private_endpoints" {
  description = <<-EOT
    Private endpoints keyed by any static label. subresource_name is databricks_ui_api (back-end
    from the workspace network, front-end from a transit network) or browser_authentication (one
    per region, for single sign-on).
  EOT
  type = map(object({
    subnet_id            = string
    subresource_name     = optional(string, "databricks_ui_api")
    private_dns_zone_ids = optional(list(string), [])
  }))
  default = {}

  validation {
    condition     = alltrue([for e in values(var.private_endpoints) : contains(["databricks_ui_api", "browser_authentication"], e.subresource_name)])
    error_message = "subresource_name must be databricks_ui_api or browser_authentication."
  }
}

variable "private_endpoint_resource_group_name" {
  description = "Resource group for the private endpoints. Defaults to the workspace's resource group."
  type        = string
  default     = null
}

variable "storage_account_name" {
  description = "Name for the workspace (DBFS root) storage account in the managed resource group. Null lets Azure generate one."
  type        = string
  default     = null
}

variable "storage_account_sku_name" {
  description = "Redundancy of the workspace storage account, e.g. Standard_GRS, Standard_ZRS or Standard_GZRS."
  type        = string
  default     = "Standard_GRS"
}

variable "default_storage_firewall_enabled" {
  description = "Close the workspace storage account to public networks and reach it through an access connector this module creates. Clusters then need private endpoints (dfs and blob) to that account."
  type        = bool
  default     = false
}

variable "infrastructure_encryption_enabled" {
  description = "Add a second layer of encryption to the workspace storage account. Cannot be changed after creation."
  type        = bool
  default     = false
}

variable "log_analytics_workspace_id" {
  description = "Log Analytics workspace that receives diagnostic logs (premium SKU only)."
  type        = string
}

variable "tags" {
  description = "Tags applied to every resource."
  type        = map(string)
  default     = {}
}
