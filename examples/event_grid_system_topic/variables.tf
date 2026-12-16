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

variable "storage_account_name" {
  description = "Globally unique name of the storage account whose events the topic publishes (3-24 lowercase letters and digits)."
  type        = string
}

variable "tags" {
  description = "Tags applied to every resource."
  type        = map(string)
  default     = { environment = "lab" }
}
