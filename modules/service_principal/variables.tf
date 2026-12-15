variable "name" {
  description = "Display name of the app registration and its service principal."
  type        = string

  validation {
    condition     = length(var.name) >= 1 && length(var.name) <= 120
    error_message = "name must be 1-120 characters."
  }
}

variable "description" {
  description = "What the identity is for and who owns it. Stored as the app registration's notes."
  type        = string
  default     = null
}

variable "owners" {
  description = "Object IDs of the users or service principals that own the app registration and service principal. Include the identity that runs Terraform when it only holds Application.ReadWrite.OwnedBy."
  type        = list(string)
  default     = []
}

variable "federated_identity_credentials" {
  description = <<-EOT
    Workload identity federation (the default way to authenticate; no secret to store or rotate):
    credential name => { issuer, subject }. The workload presents a token from its own identity
    provider (GitHub Actions, Azure DevOps, Kubernetes, ...) and exchanges it for an Entra ID token.
  EOT
  type = map(object({
    issuer      = string
    subject     = string
    audiences   = optional(list(string), ["api://AzureADTokenExchange"])
    description = optional(string)
  }))
  default = {}

  validation {
    condition     = alltrue([for c in values(var.federated_identity_credentials) : startswith(c.issuer, "https://")])
    error_message = "Each federated identity credential's issuer must be an https:// URL."
  }

  validation {
    condition     = length(var.federated_identity_credentials) <= 20
    error_message = "An app registration holds at most 20 federated identity credentials."
  }
}

variable "client_secret" {
  description = <<-EOT
    Opt-in client secret, for workloads that cannot use federation. Null (default) creates none.
    The secret is written to the Key Vault in `key_vault_id` and is never a module output; the
    identity that runs Terraform needs Key Vault Secrets Officer on that vault and network access
    to it. It is replaced every `rotation_days` (on the next apply after that) and each secret
    expires `expiry_days` after it was issued, so a missed rotation fails closed.
  EOT
  type = object({
    key_vault_id  = string
    secret_name   = optional(string)
    rotation_days = optional(number, 90)
    expiry_days   = optional(number, 180)
  })
  default = null

  validation {
    condition     = var.client_secret == null ? true : var.client_secret.rotation_days >= 1 && var.client_secret.expiry_days > var.client_secret.rotation_days
    error_message = "client_secret.expiry_days must be greater than rotation_days, so the old secret is still valid when the new one is issued."
  }

  validation {
    condition     = var.client_secret == null ? true : var.client_secret.expiry_days <= 730
    error_message = "client_secret.expiry_days must be 730 (two years) or less."
  }

  validation {
    condition     = var.client_secret == null ? true : var.client_secret.secret_name == null || can(regex("^[0-9A-Za-z-]{1,127}$", var.client_secret.secret_name))
    error_message = "client_secret.secret_name must be 1-127 letters, digits and hyphens."
  }
}

variable "role_assignments" {
  description = "Azure RBAC grants for the service principal: any static key => { scope, role_definition_name }. Scope is a full resource ID; prefer a resource group or resource over a whole subscription."
  type = map(object({
    scope                = string
    role_definition_name = string
    description          = optional(string)
  }))
  default = {}

  validation {
    condition     = alltrue([for r in values(var.role_assignments) : startswith(r.scope, "/")])
    error_message = "Each role assignment's scope must be a full resource ID, e.g. /subscriptions/<id>/resourceGroups/<name>."
  }
}

variable "tags" {
  description = "Tags applied to the Key Vault secret. Entra ID objects do not take Azure tags."
  type        = map(string)
  default     = {}
}
