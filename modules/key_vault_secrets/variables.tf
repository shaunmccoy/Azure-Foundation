variable "key_vault_id" {
  description = "Key Vault that receives the secrets."
  type        = string
}

variable "secrets" {
  description = "Secrets to write: name => settings. Bump `version` to rotate a value."
  type = map(object({
    version         = optional(number, 1)
    content_type    = optional(string)
    not_before_date = optional(string)
    expiration_date = optional(string)
  }))
}

variable "secret_values" {
  description = "Secret values by name. Write-only: they are sent to Key Vault but never stored in Terraform state or plans."
  type        = map(string)
  sensitive   = true
  ephemeral   = true

  validation {
    condition     = alltrue([for name in keys(var.secrets) : contains(keys(var.secret_values), name)])
    error_message = "Every key in secrets needs a value in secret_values."
  }
}

variable "tags" {
  description = "Tags applied to every secret."
  type        = map(string)
  default     = {}
}
