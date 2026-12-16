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
  description = "Microsoft Entra tenant that authenticates requests to the vault."
  type        = string
}

variable "key_vault_name" {
  description = "Globally unique name of the Key Vault (3-24 letters, digits and hyphens)."
  type        = string
}

variable "secrets_reader_principal_id" {
  description = "Object ID of the user, group or workload identity that may read secrets."
  type        = string
}

variable "tags" {
  description = "Tags applied to every resource."
  type        = map(string)
  default     = { environment = "lab" }
}
