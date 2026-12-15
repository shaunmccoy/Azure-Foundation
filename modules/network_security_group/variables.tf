variable "name" {
  description = "Network security group name."
  type        = string
}

variable "resource_group_name" {
  description = "Resource group that holds the NSG."
  type        = string
}

variable "location" {
  description = "Azure region."
  type        = string
}

variable "default_rules_enabled" {
  description = "Create the baseline rules: SSH, RDP and ICMP from the virtual network and Azure load balancer probes, then deny all other inbound."
  type        = bool
  default     = true
}

variable "rule_name_prefix" {
  description = "Prefix for the baseline rule names."
  type        = string
  default     = "DEFAULT"
}

variable "rules" {
  description = <<-EOT
    Custom rules keyed by rule name. Ports and addresses are lists: one entry or many, "*" for any;
    addresses may be CIDRs or service tags. Give application security group IDs instead of
    addresses to match by ASG. Priorities are 100-4096 and unique per direction; with
    default_rules_enabled, inbound 1001-1003, 4095 and 4096 are taken by the baseline rules.
  EOT
  type = map(object({
    priority                                   = number
    direction                                  = string
    access                                     = string
    protocol                                   = optional(string, "*")
    source_port_ranges                         = optional(list(string), ["*"])
    destination_port_ranges                    = optional(list(string), ["*"])
    source_address_prefixes                    = optional(list(string), ["*"])
    destination_address_prefixes               = optional(list(string), ["*"])
    source_application_security_group_ids      = optional(list(string), [])
    destination_application_security_group_ids = optional(list(string), [])
    description                                = optional(string)
  }))
  default = {}

  validation {
    condition = alltrue([for r in values(var.rules) :
      contains(["Inbound", "Outbound"], r.direction) && contains(["Allow", "Deny"], r.access) && contains(["Tcp", "Udp", "Icmp", "Esp", "Ah", "*"], r.protocol)
    ])
    error_message = "Each rule needs direction Inbound or Outbound, access Allow or Deny, and protocol Tcp, Udp, Icmp, Esp, Ah or *."
  }

  validation {
    condition     = alltrue([for r in values(var.rules) : r.priority >= 100 && r.priority <= 4096 && floor(r.priority) == r.priority])
    error_message = "Each rule's priority must be a whole number from 100 to 4096."
  }

  validation {
    condition     = length(distinct([for r in values(var.rules) : "${r.direction}/${r.priority}"])) == length(var.rules)
    error_message = "Rule priorities must be unique within each direction."
  }

  validation {
    condition = !var.default_rules_enabled || alltrue([for r in values(var.rules) :
      r.direction != "Inbound" || !contains([1001, 1002, 1003, 4095, 4096], r.priority)
    ])
    error_message = "Inbound priorities 1001, 1002, 1003, 4095 and 4096 belong to the baseline rules. Pick others, or set default_rules_enabled = false."
  }

  validation {
    condition = alltrue([for r in values(var.rules) :
      length(r.source_port_ranges) > 0 && length(r.destination_port_ranges) > 0 &&
      (length(r.source_address_prefixes) > 0 || length(r.source_application_security_group_ids) > 0) &&
      (length(r.destination_address_prefixes) > 0 || length(r.destination_application_security_group_ids) > 0)
    ])
    error_message = "Each rule needs at least one source and destination port range, and addresses or application security groups on both sides."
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
