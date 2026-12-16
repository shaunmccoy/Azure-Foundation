### SUBNET NETWORK RULES ###
# Network security groups for subnets whose traffic is restricted or documented explicitly,
# for example the path from API Management to the private endpoints.

module "subnet_nsg" {
  source   = "../../modules/network_security_group"
  for_each = var.subnet_nsg_rules

  name                       = "${local.prefix}-${upper(each.key)}-NSG"
  resource_group_name        = azurerm_resource_group.this["NET"].name
  location                   = var.location
  default_rules_enabled      = false
  rules                      = each.value
  log_analytics_workspace_id = local.log_analytics_workspace_id
  tags                       = local.common_tags
}

resource "azurerm_subnet_network_security_group_association" "subnet_nsg" {
  for_each = var.subnet_nsg_rules

  subnet_id                 = module.vnet.subnet_ids[each.key]
  network_security_group_id = module.subnet_nsg[each.key].id
}
