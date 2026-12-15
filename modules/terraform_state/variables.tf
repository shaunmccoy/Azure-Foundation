variable "name" {
  description = "Storage account name (3-24 lowercase letters and digits, globally unique)."
  type        = string
}

variable "resource_group_name" {
  description = "Existing resource group for the state storage account."
  type        = string
}

variable "location" {
  description = "Azure region."
  type        = string
}

variable "account_replication_type" {
  description = "GZRS keeps state through a zone or region loss. Use GRS in regions without zones."
  type        = string
  default     = "GZRS"
}

variable "container_name" {
  description = "Blob container that holds the state files."
  type        = string
  default     = "tfstate"
}

variable "private_endpoint" {
  description = "Private endpoint for the blob service. Null leaves the account reachable only by the subnets in allowed_subnet_ids."
  type = object({
    subnet_id            = string
    private_dns_zone_ids = optional(list(string), [])
  })
  default = null
}

variable "allowed_subnet_ids" {
  description = "Subnets (with the Microsoft.Storage service endpoint) allowed through the firewall, e.g. build agents."
  type        = list(string)
  default     = []
}

variable "contributor_principal_ids" {
  description = "Identities that run Terraform: any static key => principal ID. Each gets Storage Blob Data Contributor on the container."
  type        = map(string)
  default     = {}
}

variable "delete_lock_enabled" {
  description = "Protect the account with a CanNotDelete lock."
  type        = bool
  default     = true
}

variable "log_analytics_workspace_id" {
  description = "Log Analytics workspace that receives blob audit logs."
  type        = string
}

variable "tags" {
  description = "Tags applied to every resource."
  type        = map(string)
  default     = {}
}
