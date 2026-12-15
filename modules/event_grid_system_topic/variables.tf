variable "name" {
  description = "System topic name."
  type        = string
}

variable "resource_group_name" {
  description = "Resource group that holds the system topic."
  type        = string
}

variable "location" {
  description = "Region of the source resource, or \"global\" for global sources such as subscriptions and resource groups."
  type        = string
}

variable "source_resource_id" {
  description = "ID of the Azure resource whose events the topic publishes. One system topic per source."
  type        = string
}

variable "topic_type" {
  description = "Event Grid topic type of the source, e.g. Microsoft.Storage.StorageAccounts or Microsoft.KeyVault.vaults."
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z0-9]+(\\.[A-Za-z0-9]+)+$", var.topic_type))
    error_message = "topic_type is dot-separated, e.g. Microsoft.Storage.StorageAccounts, not the slash-separated resource type."
  }
}

variable "identity_ids" {
  description = "User-assigned identities to attach in addition to the system-assigned identity."
  type        = list(string)
  default     = []
}

variable "log_analytics_workspace_id" {
  description = "Log Analytics workspace that receives delivery-failure logs and metrics."
  type        = string
}

variable "tags" {
  description = "Tags applied to every resource."
  type        = map(string)
  default     = {}
}
