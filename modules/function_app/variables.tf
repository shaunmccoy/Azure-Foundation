variable "name" {
  description = "Function app name (globally unique outside an App Service Environment; becomes <name>.azurewebsites.net)."
  type        = string
}

variable "resource_group_name" {
  description = "Resource group that holds the function app."
  type        = string
}

variable "location" {
  description = "Azure region. Must match the plan's region."
  type        = string
}

variable "service_plan_id" {
  description = "Plan that runs the app: a dedicated (Basic or higher, including Isolated v2) or Elastic Premium plan."
  type        = string
}

variable "os_type" {
  description = "Linux or Windows. Must match the plan's os_type."
  type        = string
  default     = "Linux"

  validation {
    condition     = contains(["Linux", "Windows"], var.os_type)
    error_message = "os_type must be Linux or Windows."
  }
}

variable "storage_account_id" {
  description = "Storage account the Functions host uses for its state. The app reaches it with its managed identity, so the account needs no shared key access."
  type        = string
}

variable "storage_role_assignments_enabled" {
  description = "Grant the app's identity the blob, queue and table data roles the Functions host needs on the storage account. Set false when the roles are assigned elsewhere."
  type        = bool
  default     = true
}

variable "application_stack" {
  description = "Language runtime; set one. Null leaves the platform default. python_version is Linux only. Set use_dotnet_isolated_runtime with dotnet_version for the isolated worker model."
  type = object({
    dotnet_version              = optional(string)
    use_dotnet_isolated_runtime = optional(bool)
    node_version                = optional(string)
    python_version              = optional(string)
    java_version                = optional(string)
    powershell_core_version     = optional(string)
    use_custom_runtime          = optional(bool)
  })
  default = null

  validation {
    condition     = var.application_stack == null ? true : (var.os_type == "Linux" || var.application_stack.python_version == null)
    error_message = "python_version is Linux only."
  }
}

variable "app_settings" {
  description = "App settings (environment variables). Reference secrets as @Microsoft.KeyVault(SecretUri=...) instead of putting values here."
  type        = map(string)
  default     = {}
}

variable "application_insights_connection_string" {
  description = "Connection string of the Application Insights component that receives the app's telemetry."
  type        = string
  default     = null
  sensitive   = true
}

variable "identity_ids" {
  description = "User-assigned identities to attach in addition to the system-assigned identity."
  type        = list(string)
  default     = []
}

variable "key_vault_reference_identity_id" {
  description = "User-assigned identity (from identity_ids) used to resolve Key Vault references. Null uses the system-assigned identity."
  type        = string
  default     = null
}

variable "always_on" {
  description = "Keep the host loaded when idle. True for dedicated plans; set false on Elastic Premium plans, which keep instances warm themselves."
  type        = bool
  default     = true
}

variable "minimum_tls_version" {
  description = "Lowest TLS version accepted by the app and its deployment (SCM) site: 1.2 or 1.3."
  type        = string
  default     = "1.2"

  validation {
    condition     = contains(["1.2", "1.3"], var.minimum_tls_version)
    error_message = "minimum_tls_version must be 1.2 or 1.3."
  }
}

variable "virtual_network_subnet_id" {
  description = "Subnet for outbound (regional VNet integration) traffic, delegated to Microsoft.Web/serverFarms. Needed to reach a storage account that has no public access. Not used inside an App Service Environment."
  type        = string
  default     = null
}

variable "public_network_access_enabled" {
  description = "Serve the app on its public endpoint. Leave false and use private_endpoint, or host the app in an internal App Service Environment."
  type        = bool
  default     = false
}

variable "private_endpoint" {
  description = "Private endpoint for inbound traffic. `private_dns_zone_ids` is the privatelink.azurewebsites.net zone. Not available inside an App Service Environment."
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
