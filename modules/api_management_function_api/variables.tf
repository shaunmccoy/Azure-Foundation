variable "name" {
  description = "API identifier within the API Management service, e.g. document-index."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9-]{0,78}[a-z0-9]$", var.name))
    error_message = "name must be lowercase letters, digits and hyphens."
  }
}

variable "api_management_name" {
  description = "API Management service that publishes the API."
  type        = string
}

variable "resource_group_name" {
  description = "Resource group of the API Management service."
  type        = string
}

variable "display_name" {
  description = "Name shown in the developer portal. Defaults to name."
  type        = string
  default     = null
}

variable "description" {
  description = "What the API is for."
  type        = string
  default     = null
}

variable "path" {
  description = "URL suffix on the gateway: https://<gateway>/<path>/<operation>."
  type        = string
}

variable "subscription_required" {
  description = "Require a subscription key (Ocp-Apim-Subscription-Key) on every call."
  type        = bool
  default     = true
}

variable "operations" {
  description = <<-EOT
    Operations keyed by operation ID. Each maps one gateway route to one HTTP-triggered function.
    url_template defaults to /<operation ID>, which matches a function of the same name behind
    a backend URL ending in /api.
  EOT
  type = map(object({
    method       = string
    url_template = optional(string)
    display_name = optional(string)
    description  = optional(string)
  }))

  validation {
    condition     = length(var.operations) > 0
    error_message = "Define at least one operation."
  }

  validation {
    condition     = alltrue([for o in values(var.operations) : contains(["GET", "POST", "PUT", "PATCH", "DELETE", "HEAD", "OPTIONS"], o.method)])
    error_message = "Each operation's method must be an upper-case HTTP method."
  }
}

variable "backend" {
  description = "Function App that serves the API. url is its base URL including the route prefix, e.g. https://<app>.azurewebsites.net/api."
  type = object({
    url             = string
    function_app_id = optional(string)
  })

  validation {
    condition     = startswith(var.backend.url, "https://")
    error_message = "backend.url must use https."
  }
}

variable "regional_backends" {
  description = <<-EOT
    Function Apps in other gateway regions, keyed by the region's display name as API Management
    reports it (e.g. "East US 2"). A gateway in a listed region calls that region's Function App;
    every other gateway calls backend.
  EOT
  type = map(object({
    url             = string
    function_app_id = optional(string)
  }))
  default = {}

  validation {
    condition     = alltrue([for b in values(var.regional_backends) : startswith(b.url, "https://")])
    error_message = "Every regional backend url must use https."
  }
}

variable "backend_auth" {
  description = <<-EOT
    How the gateway authenticates to the Function App.
    managed_identity: the service's identity gets a token for `resource` (the Function App's
      Entra application ID URI); set `client_id` to use a user-assigned identity.
    function_key: sends the x-functions-key header from the named value `named_value`
      (keep the key in Key Vault and expose it as a named value).
    none: no credential is added.
  EOT
  type = object({
    type        = string
    resource    = optional(string)
    client_id   = optional(string)
    named_value = optional(string)
  })

  validation {
    condition     = contains(["managed_identity", "function_key", "none"], var.backend_auth.type)
    error_message = "backend_auth.type must be managed_identity, function_key or none."
  }

  validation {
    condition     = var.backend_auth.type != "managed_identity" || var.backend_auth.resource != null
    error_message = "backend_auth.resource is required for managed_identity."
  }

  validation {
    condition     = var.backend_auth.type != "function_key" || var.backend_auth.named_value != null
    error_message = "backend_auth.named_value is required for function_key."
  }
}

variable "circuit_breaker" {
  description = "Stop sending requests to a failing Function App for trip_duration once failure_count server errors occur within interval. Null disables it."
  type = object({
    failure_count = optional(number, 10)
    interval      = optional(string, "PT1M")
    trip_duration = optional(string, "PT1M")
  })
  default = {}
}

variable "failure_logging" {
  description = <<-EOT
    Record failures as traces in the service's Application Insights: a gateway error with its
    source, reason, policy scope and section, and a backend 5xx with the first
    response_characters of the Function App's response (where it reports exception details such
    as a downstream queue error). Values that look like credentials are replaced with ***
    before anything is written. Null disables it.
  EOT
  type = object({
    response_characters = optional(number, 2048)
  })
  default = {}

  validation {
    condition     = var.failure_logging == null || try(var.failure_logging.response_characters >= 0 && var.failure_logging.response_characters <= 8192, false)
    error_message = "failure_logging.response_characters must be between 0 and 8192."
  }
}

variable "diagnostics_enabled" {
  description = "Create request diagnostics for this API with credential masking. Needs diagnostic_logger_id. False inherits the service-wide diagnostic only."
  type        = bool
  default     = false
}

variable "diagnostic_logger_id" {
  description = "API Management logger (Application Insights) that receives this API's request diagnostics."
  type        = string
  default     = null
}

variable "masked_headers" {
  description = "Request and response headers whose values are masked in diagnostics."
  type        = set(string)
  default     = ["Authorization", "Ocp-Apim-Subscription-Key", "x-functions-key", "Cookie", "Set-Cookie"]
}

variable "masked_query_parameters" {
  description = "Query parameters whose values are hidden in logged URLs."
  type        = set(string)
  default     = ["code", "subscription-key", "sig", "access_token"]
}
