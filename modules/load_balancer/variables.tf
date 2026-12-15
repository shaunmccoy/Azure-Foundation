variable "name" {
  description = "Load balancer name."
  type        = string
}

variable "resource_group_name" {
  description = "Resource group that holds the load balancer."
  type        = string
}

variable "location" {
  description = "Azure region."
  type        = string
}

variable "frontend_ip_configurations" {
  description = <<-EOT
    Internal frontends keyed by name. A null `private_ip_address` is assigned from the subnet;
    a given one is static. Frontends are zone-redundant; set `zones = []` only in regions
    without availability zones.
  EOT
  type = map(object({
    subnet_id          = string
    private_ip_address = optional(string)
    zones              = optional(list(string), ["1", "2", "3"])
  }))

  validation {
    condition     = length(var.frontend_ip_configurations) > 0
    error_message = "At least one frontend IP configuration is required."
  }
}

variable "backend_address_pools" {
  description = "Names of the backend address pools to create. Members are attached by the caller (NIC association or scale set)."
  type        = set(string)
  default     = []
}

variable "probes" {
  description = "Health probes keyed by name. `request_path` is required for Http and Https probes and not allowed for Tcp."
  type = map(object({
    port                = number
    protocol            = optional(string, "Tcp")
    request_path        = optional(string)
    interval_in_seconds = optional(number, 15)
    probe_threshold     = optional(number, 1)
  }))
  default = {}

  validation {
    condition     = alltrue([for probe in var.probes : contains(["Tcp", "Http", "Https"], probe.protocol)])
    error_message = "Probe protocol must be Tcp, Http or Https."
  }

  validation {
    condition     = alltrue([for probe in var.probes : (probe.protocol == "Tcp") == (probe.request_path == null)])
    error_message = "Http and Https probes need a request_path; Tcp probes must not have one."
  }
}

variable "rules" {
  description = <<-EOT
    Load-balancing rules keyed by name. Names refer to keys of `frontend_ip_configurations`
    and `probes` and to entries of `backend_address_pools`. For an HA-ports rule use
    protocol "All" with both ports 0.
  EOT
  type = map(object({
    frontend_ip_configuration_name = string
    backend_address_pool_name      = string
    probe_name                     = optional(string)
    protocol                       = optional(string, "Tcp")
    frontend_port                  = number
    backend_port                   = number
    floating_ip_enabled            = optional(bool, false)
    idle_timeout_in_minutes        = optional(number, 4)
    load_distribution              = optional(string, "Default")
    tcp_reset_enabled              = optional(bool, true)
  }))
  default = {}

  validation {
    condition     = alltrue([for rule in var.rules : contains(keys(var.frontend_ip_configurations), rule.frontend_ip_configuration_name)])
    error_message = "Every rule's frontend_ip_configuration_name must be a key of frontend_ip_configurations."
  }

  validation {
    condition     = alltrue([for rule in var.rules : contains(var.backend_address_pools, rule.backend_address_pool_name)])
    error_message = "Every rule's backend_address_pool_name must be listed in backend_address_pools."
  }

  validation {
    condition     = alltrue([for rule in var.rules : rule.probe_name == null || contains(keys(var.probes), coalesce(rule.probe_name, "none"))])
    error_message = "Every rule's probe_name must be a key of probes."
  }

  validation {
    condition     = alltrue([for rule in var.rules : (rule.protocol == "All") == (rule.frontend_port == 0 && rule.backend_port == 0)])
    error_message = "Ports 0/0 (HA ports) go with protocol All, and protocol All needs ports 0/0."
  }
}

variable "nat_rules" {
  description = <<-EOT
    Inbound NAT rules keyed by name. Either set `frontend_port` to forward one port to a single
    machine (associate its NIC with the rule yourself), or set `frontend_port_start`,
    `frontend_port_end` and `backend_address_pool_name` to map a port range across a pool.
  EOT
  type = map(object({
    frontend_ip_configuration_name = string
    protocol                       = optional(string, "Tcp")
    backend_port                   = number
    frontend_port                  = optional(number)
    frontend_port_start            = optional(number)
    frontend_port_end              = optional(number)
    backend_address_pool_name      = optional(string)
    floating_ip_enabled            = optional(bool, false)
    idle_timeout_in_minutes        = optional(number, 4)
    tcp_reset_enabled              = optional(bool, true)
  }))
  default = {}

  validation {
    condition     = alltrue([for rule in var.nat_rules : contains(keys(var.frontend_ip_configurations), rule.frontend_ip_configuration_name)])
    error_message = "Every NAT rule's frontend_ip_configuration_name must be a key of frontend_ip_configurations."
  }

  validation {
    condition = alltrue([for rule in var.nat_rules :
      rule.frontend_port != null
      ? rule.frontend_port_start == null && rule.frontend_port_end == null && rule.backend_address_pool_name == null
      : rule.frontend_port_start != null && rule.frontend_port_end != null && rule.backend_address_pool_name != null
    ])
    error_message = "A NAT rule takes either frontend_port alone, or frontend_port_start, frontend_port_end and backend_address_pool_name together."
  }

  validation {
    condition     = alltrue([for rule in var.nat_rules : rule.backend_address_pool_name == null || contains(var.backend_address_pools, coalesce(rule.backend_address_pool_name, "none"))])
    error_message = "Every NAT rule's backend_address_pool_name must be listed in backend_address_pools."
  }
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
