variable "name" {
  description = "Cognitive Services (Azure AI services) account name."
  type        = string
}

variable "resource_group_name" {
  description = "Resource group that holds the account."
  type        = string
}

variable "location" {
  description = "Azure region."
  type        = string
}

variable "kind" {
  description = "API kind, e.g. AIServices, OpenAI, CognitiveServices, TextAnalytics, ComputerVision, FormRecognizer, SpeechServices."
  type        = string
}

variable "sku_name" {
  description = "SKU, e.g. S0. The values available depend on kind."
  type        = string
  default     = "S0"
}

variable "custom_subdomain_name" {
  description = "Subdomain of the account's endpoint (globally unique). Needed for Entra ID authentication and private endpoints, so it defaults to the lower-cased name. Cannot be changed later."
  type        = string
  default     = null
}

variable "local_auth_enabled" {
  description = "Allow access-key authentication. Leave false; grant Entra ID roles through role_assignments."
  type        = bool
  default     = false
}

variable "public_network_access_enabled" {
  description = "Allow access over the public endpoint, limited to network_acls. Leave false and use private_endpoint."
  type        = bool
  default     = false
}

variable "network_acls" {
  description = "Exceptions to the deny-by-default firewall. `bypass` (\"AzureServices\" or \"None\") is accepted only by some kinds, such as OpenAI and AIServices."
  type = object({
    ip_rules   = optional(list(string), [])
    subnet_ids = optional(list(string), [])
    bypass     = optional(string)
  })
  default = {}

  validation {
    condition     = var.network_acls.bypass == null ? true : contains(["AzureServices", "None"], var.network_acls.bypass)
    error_message = "network_acls.bypass must be AzureServices or None."
  }
}

variable "outbound_network_access_restricted" {
  description = "Block outbound calls from the account except to allowed_fqdns (data-exfiltration protection)."
  type        = bool
  default     = false
}

variable "allowed_fqdns" {
  description = "Hosts the account may call when outbound_network_access_restricted is true."
  type        = list(string)
  default     = []
}

variable "identity_ids" {
  description = "User-assigned identities to attach in addition to the system-assigned identity."
  type        = list(string)
  default     = []
}

variable "customer_managed_key" {
  description = "Encrypt with a Key Vault key instead of a Microsoft-managed key. `identity_client_id` is the client ID of a user-assigned identity in identity_ids that can use the key."
  type = object({
    key_vault_key_id   = string
    identity_client_id = string
  })
  default = null

  validation {
    condition     = var.customer_managed_key == null || length(var.identity_ids) > 0
    error_message = "customer_managed_key needs the user-assigned identity that reads the key in identity_ids."
  }
}

variable "role_assignments" {
  description = "Azure RBAC grants on the account: any static key => { principal_id, role_definition_name }, e.g. Cognitive Services User."
  type = map(object({
    principal_id         = string
    role_definition_name = string
  }))
  default = {}
}

variable "private_endpoint" {
  description = "Private endpoint for the account. `private_dns_zone_ids` are the privatelink zones for the kind (privatelink.cognitiveservices.azure.com, plus privatelink.openai.azure.com and privatelink.services.ai.azure.com where they apply)."
  type = object({
    subnet_id            = string
    private_dns_zone_ids = optional(list(string), [])
    resource_group_name  = optional(string)
  })
  default = null
}

variable "log_analytics_workspace_id" {
  description = "Log Analytics workspace that receives diagnostics."
  type        = string
}

variable "tags" {
  description = "Tags applied to every resource."
  type        = map(string)
  default     = {}
}
