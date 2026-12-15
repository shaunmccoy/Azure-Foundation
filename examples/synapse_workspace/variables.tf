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

variable "synapse_workspace_name" {
  description = "Globally unique name of the Synapse workspace (1-50 lowercase letters, digits and hyphens)."
  type        = string
}

variable "storage_account_name" {
  description = "Globally unique name of the workspace's Data Lake storage account (3-24 lowercase letters and digits)."
  type        = string
}

variable "entra_administrator" {
  description = "Microsoft Entra ID administrator of the workspace; use a group. There is no SQL login or password."
  type = object({
    login     = string
    object_id = string
    tenant_id = string
  })
}

variable "terraform_runner_subnet_id" {
  description = "Existing subnet the machine running Terraform sits in (for example a build agent subnet), with the Microsoft.Storage service endpoint. It is let through the data lake's firewall so Terraform can create the workspace's file system."
  type        = string
}

variable "tags" {
  description = "Tags applied to every resource."
  type        = map(string)
  default     = { environment = "lab" }
}
