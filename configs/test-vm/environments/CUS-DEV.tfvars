hub_subscription_id = "00000000-0000-0000-0000-000000000004"
subscription_id     = "00000000-0000-0000-0000-000000000004"
tenant_id           = "00000000-0000-0000-0000-000000000000"
env                 = "DEV"
tla                 = "azr"
business_unit       = "INFR"
cost_center         = "0000"
location            = "centralus"

# Subnet whose connectivity is under test.
subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000004/resourceGroups/CUS-HUB-D-NET-RG/providers/Microsoft.Network/virtualNetworks/CUS-HUB-D-VNET/subnets/InfoBlox"

# Private-link test target; remove the block to skip it.
cognitive_service = {
  kind                         = "CognitiveServices"
  sku_name                     = "S0"
  vnet_name                    = "CUS-HUB-D-VNET"
  vnet_resource_group_name     = "CUS-HUB-D-NET-RG"
  private_endpoint_subnet_name = "PrivateLink"
}
