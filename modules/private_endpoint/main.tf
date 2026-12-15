resource "azurerm_private_endpoint" "this" {
  name                          = var.name
  location                      = var.location
  resource_group_name           = var.resource_group_name
  subnet_id                     = var.subnet_id
  custom_network_interface_name = var.custom_network_interface_name
  tags                          = var.tags

  private_service_connection {
    name                           = var.name
    private_connection_resource_id = var.private_connection_resource_id
    is_manual_connection           = var.is_manual_connection
    subresource_names              = length(var.subresource_names) == 0 ? null : var.subresource_names
    request_message                = var.request_message
  }

  dynamic "ip_configuration" {
    for_each = var.static_ip_addresses

    content {
      name               = ip_configuration.key
      private_ip_address = ip_configuration.value.private_ip_address
      subresource_name   = one(var.subresource_names)
      member_name        = coalesce(ip_configuration.value.member_name, one(var.subresource_names), "default")
    }
  }

  # Registers the A record in the central zone; no hand-written DNS records.
  dynamic "private_dns_zone_group" {
    for_each = length(var.private_dns_zone_ids) == 0 ? [] : [var.private_dns_zone_ids]

    content {
      name                 = "default"
      private_dns_zone_ids = private_dns_zone_group.value
    }
  }
}
