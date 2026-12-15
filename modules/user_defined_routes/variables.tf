variable "name" {
  description = "Route table name."
  type        = string
}

variable "resource_group_name" {
  description = "Resource group that holds the route table."
  type        = string
}

variable "location" {
  description = "Azure region."
  type        = string
}

variable "bgp_route_propagation_enabled" {
  description = "Whether routes learned from the virtual network gateway propagate to this table."
  type        = bool
  default     = true
}

variable "internet_route_cidrs" {
  description = "Destination CIDRs that are allowed straight out to the Internet."
  type        = list(string)
  default     = []
}

variable "black_hole_route_cidrs" {
  description = "Destination CIDRs that are dropped (next hop None), e.g. other environments."
  type        = list(string)
  default     = []
}

variable "routes" {
  description = <<-EOT
    Additional routes keyed by route name: { address_prefix, next_hop_type, next_hop_in_ip_address }.
    `address_prefix` is a CIDR or a service tag. `next_hop_in_ip_address` is the firewall or
    appliance IP, set only when next_hop_type is VirtualAppliance; it may come from another resource.
  EOT
  type = map(object({
    address_prefix         = string
    next_hop_type          = string
    next_hop_in_ip_address = optional(string)
  }))
  default = {}

  validation {
    condition     = alltrue([for r in values(var.routes) : contains(["VirtualNetworkGateway", "VnetLocal", "Internet", "VirtualAppliance", "None"], r.next_hop_type)])
    error_message = "Each route's next_hop_type must be VirtualNetworkGateway, VnetLocal, Internet, VirtualAppliance or None."
  }

  validation {
    condition     = alltrue([for r in values(var.routes) : (r.next_hop_type == "VirtualAppliance") == (r.next_hop_in_ip_address != null)])
    error_message = "Set a route's next_hop_in_ip_address only (and always) when its next_hop_type is VirtualAppliance."
  }

  validation {
    condition     = alltrue([for name in keys(var.routes) : can(regex("^[A-Za-z0-9][A-Za-z0-9._-]{0,79}$", name)) && name != "DefaultRoute" && !startswith(name, "INTERNET-") && !startswith(name, "BLACK-HOLE-")])
    error_message = "Route names must be 1-80 letters, digits, periods, underscores or hyphens, and must not be DefaultRoute or start with INTERNET- or BLACK-HOLE-, which this module generates."
  }
}

variable "default_route_enabled" {
  description = "Create the 0.0.0.0/0 route. Set false for a table that only overrides specific prefixes and leaves the default to Azure or BGP."
  type        = bool
  default     = true
}

variable "default_next_hop_type" {
  description = "Next hop for 0.0.0.0/0."
  type        = string
  default     = "VirtualNetworkGateway"

  validation {
    condition     = contains(["VirtualNetworkGateway", "VnetLocal", "Internet", "VirtualAppliance", "None"], var.default_next_hop_type)
    error_message = "default_next_hop_type must be VirtualNetworkGateway, VnetLocal, Internet, VirtualAppliance or None."
  }
}

variable "default_next_hop_ip_address" {
  description = "Firewall/NVA IP. Required when default_next_hop_type is VirtualAppliance."
  type        = string
  default     = null

  validation {
    condition     = (var.default_next_hop_type == "VirtualAppliance") == (var.default_next_hop_ip_address != null)
    error_message = "Set default_next_hop_ip_address only (and always) when default_next_hop_type is VirtualAppliance."
  }
}

variable "tags" {
  description = "Tags applied to every resource."
  type        = map(string)
  default     = {}
}
