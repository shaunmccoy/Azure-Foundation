variable "name" {
  description = "Private endpoint name."
  type        = string
}

variable "resource_group_name" {
  description = "Resource group that holds the private endpoint."
  type        = string
}

variable "location" {
  description = "Azure region. Must match the subnet's virtual network, not the target resource."
  type        = string
}

variable "subnet_id" {
  description = "Subnet the endpoint's network interface is placed in."
  type        = string
}

variable "private_connection_resource_id" {
  description = "Resource ID of the service the endpoint connects to (storage account, SQL server, Private Link service, ...)."
  type        = string
}

variable "subresource_names" {
  description = "Target sub-resource (group ID), e.g. [\"blob\"], [\"vault\"], [\"sqlServer\"]. Leave empty for a Private Link service."
  type        = list(string)
  default     = []

  validation {
    condition     = length(var.subresource_names) <= 1
    error_message = "A private endpoint connects to one sub-resource. Create one endpoint per sub-resource."
  }
}

variable "private_dns_zone_ids" {
  description = "IDs of the privatelink.* zone(s) the endpoint registers its A record in. Empty leaves DNS to you."
  type        = list(string)
  default     = []
}

variable "is_manual_connection" {
  description = "Request approval from the target's owner instead of auto-approving. Needed when you have no rights on the target."
  type        = bool
  default     = false
}

variable "request_message" {
  description = "Message shown to the target's owner. Required (and only allowed) when is_manual_connection is true."
  type        = string
  default     = null

  validation {
    condition     = var.is_manual_connection == (var.request_message != null)
    error_message = "Set request_message only (and always) when is_manual_connection is true."
  }
}

variable "static_ip_addresses" {
  description = <<-EOT
    Fixed private IPs, for services whose firewall rules or DNS need a known address:
    any static key => { private_ip_address, member_name }. Empty lets Azure pick from the subnet.
    `member_name` defaults to the sub-resource name, which is right for single-IP services.
  EOT
  type = map(object({
    private_ip_address = string
    member_name        = optional(string)
  }))
  default = {}
}

variable "custom_network_interface_name" {
  description = "Name for the endpoint's network interface. Null lets Azure generate one."
  type        = string
  default     = null
}

variable "tags" {
  description = "Tags applied to every resource."
  type        = map(string)
  default     = {}
}
