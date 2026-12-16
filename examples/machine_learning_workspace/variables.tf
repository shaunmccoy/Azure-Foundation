variable "subscription_id" {
  description = "Subscription to deploy the example into."
  type        = string
}

variable "location" {
  description = "Azure region."
  type        = string
  default     = "centralus"
}

variable "name_prefix" {
  description = "Prefix for resource names."
  type        = string
  default     = "EXAMPLE-LAB"
}

variable "tenant_id" {
  description = "Microsoft Entra tenant that authenticates requests to the Key Vault."
  type        = string
}

variable "storage_account_name" {
  description = "Globally unique name of the workspace's storage account (3-24 lowercase letters and digits)."
  type        = string
}

variable "key_vault_name" {
  description = "Globally unique name of the workspace's Key Vault (3-24 letters, digits and hyphens)."
  type        = string
}

variable "tags" {
  description = "Tags applied to every resource."
  type        = map(string)
  default     = { environment = "lab" }
}
