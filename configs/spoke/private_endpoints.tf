### PRIVATE ENDPOINTS (PEP) ###
# Workload resources reached privately from inside the network: for example the Function App
# that API Management calls. The resource keeps public network access off; this endpoint is
# its only way in.
#
#   APIManagement subnet --443--> PrivateLink subnet (endpoint) --> Function App
#
# Name resolution: the endpoint registers <app>.privatelink.azurewebsites.net in the central
# zone, and the virtual network's DNS servers must forward privatelink zones to Azure DNS.

module "private_endpoint" {
  source   = "../../modules/private_endpoint"
  for_each = var.private_endpoints

  name                           = "PRIVATELINK-${upper(each.value.subresource)}-${upper(each.key)}"
  resource_group_name            = azurerm_resource_group.this["PRIVATELINK"].name
  location                       = var.location
  subnet_id                      = module.vnet.subnet_ids["PrivateLink"]
  private_connection_resource_id = each.value.resource_id
  subresource_names              = [each.value.subresource]
  private_dns_zone_ids           = each.value.private_dns_zone == null ? [] : [local.central_dns_zone_ids[each.value.private_dns_zone]]
  tags                           = local.common_tags
}
