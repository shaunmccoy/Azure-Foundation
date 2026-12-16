variable "name" {
  description = "Web app name (globally unique outside an App Service Environment; becomes <name>.azurewebsites.net)."
  type        = string
}

variable "resource_group_name" {
  description = "Resource group that holds the web app."
  type        = string
}

variable "location" {
  description = "Azure region. Must match the plan's region."
  type        = string
}

variable "service_plan_id" {
  description = "App Service plan that runs the app."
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

variable "application_stack" {
  description = <<-EOT
    Runtime of the app; set one runtime, or docker_image_name for a container. Null leaves the
    platform default. Version formats differ by OS (dotnet_version is "8.0" on Linux, "v8.0" on
    Windows). python_version, java_server and java_server_version are Linux only; tomcat_version
    is Windows only. Container images are pulled with a managed identity, never a registry
    password: the system-assigned identity, or the user-assigned one whose client ID is given.
  EOT
  type = object({
    dotnet_version                        = optional(string)
    node_version                          = optional(string)
    python_version                        = optional(string)
    php_version                           = optional(string)
    java_version                          = optional(string)
    java_server                           = optional(string)
    java_server_version                   = optional(string)
    tomcat_version                        = optional(string)
    docker_image_name                     = optional(string)
    docker_registry_url                   = optional(string)
    container_registry_identity_client_id = optional(string)
  })
  default = null

  validation {
    condition = var.application_stack == null ? true : (
      var.os_type == "Linux"
      ? var.application_stack.tomcat_version == null
      : var.application_stack.python_version == null && var.application_stack.java_server == null && var.application_stack.java_server_version == null
    )
    error_message = "tomcat_version is Windows only; python_version, java_server and java_server_version are Linux only."
  }
}

variable "app_settings" {
  description = "App settings (environment variables). Reference secrets as @Microsoft.KeyVault(SecretUri=...) instead of putting values here."
  type        = map(string)
  default     = {}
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
  description = "Keep the app loaded when idle. Needs a Basic or higher plan."
  type        = bool
  default     = true
}

variable "health_check_path" {
  description = "Path the platform probes to take unhealthy instances out of rotation, e.g. /healthz."
  type        = string
  default     = null
}

variable "health_check_eviction_time_in_min" {
  description = "Minutes an instance may fail the health check before it is removed (2-10). Used with health_check_path."
  type        = number
  default     = 10

  validation {
    condition     = var.health_check_eviction_time_in_min >= 2 && var.health_check_eviction_time_in_min <= 10
    error_message = "health_check_eviction_time_in_min must be between 2 and 10."
  }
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

variable "websockets_enabled" {
  description = "Allow WebSocket connections."
  type        = bool
  default     = false
}

variable "client_affinity_enabled" {
  description = "Pin clients to an instance with an ARR affinity cookie. Leave false for stateless apps."
  type        = bool
  default     = false
}

variable "virtual_network_subnet_id" {
  description = "Subnet for outbound (regional VNet integration) traffic, delegated to Microsoft.Web/serverFarms. Not used inside an App Service Environment."
  type        = string
  default     = null
}

variable "public_network_access_enabled" {
  description = "Serve the app on its public endpoint. Leave false and use private_endpoint, or host the app in an internal App Service Environment."
  type        = bool
  default     = false
}

variable "ip_restrictions" {
  description = "Inbound allow rules keyed by rule name, each with exactly one of ip_address (CIDR), service_tag or virtual_network_subnet_id. Once a rule exists, all other traffic is denied. front_door_ids limits a rule to those Front Door profiles."
  type = map(object({
    priority                  = number
    ip_address                = optional(string)
    service_tag               = optional(string)
    virtual_network_subnet_id = optional(string)
    front_door_ids            = optional(list(string), [])
  }))
  default = {}

  validation {
    condition = alltrue([
      for r in values(var.ip_restrictions) :
      length([for source in [r.ip_address, r.service_tag, r.virtual_network_subnet_id] : source if source != null]) == 1
    ])
    error_message = "Each ip_restrictions rule needs exactly one of ip_address, service_tag or virtual_network_subnet_id."
  }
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
