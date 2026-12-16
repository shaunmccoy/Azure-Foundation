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

variable "admin_ssh_public_key" {
  description = "SSH public key for the backend VM's administrator account (azureadmin). Password login is disabled."
  type        = string
}

variable "tags" {
  description = "Tags applied to every resource."
  type        = map(string)
  default     = { environment = "lab" }
}
