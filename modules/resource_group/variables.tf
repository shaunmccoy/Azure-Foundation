variable "name" {
  description = "Resource group name. Build it from your naming convention in the calling configuration."
  type        = string

  validation {
    condition     = can(regex("^[-\\w.()]{1,90}$", var.name)) && !endswith(var.name, ".")
    error_message = "name must be 1-90 letters, digits, underscores, hyphens, periods or parentheses, and must not end with a period."
  }
}

variable "location" {
  description = "Azure region that stores the resource group's metadata."
  type        = string
}

variable "lock_level" {
  description = <<-EOT
    Management lock on the resource group: CanNotDelete or ReadOnly. Null means no lock.
    A lock is inherited by every resource in the group, so CanNotDelete also stops Terraform
    from deleting or replacing them. Use it for groups whose contents rarely change.
  EOT
  type        = string
  default     = null

  validation {
    condition     = contains(["CanNotDelete", "ReadOnly"], coalesce(var.lock_level, "CanNotDelete"))
    error_message = "lock_level must be CanNotDelete, ReadOnly or null."
  }
}

variable "role_assignments" {
  description = "Azure RBAC grants on the resource group: any static key => { principal_id, role_definition_name }."
  type = map(object({
    principal_id         = string
    role_definition_name = string
    principal_type       = optional(string)
  }))
  default = {}
}

variable "tags" {
  description = "Tags applied to the resource group. Resources inside it do not inherit them."
  type        = map(string)
  default     = {}
}
