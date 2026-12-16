hub_subscription_id = "00000000-0000-0000-0000-000000000003"
subscription_id     = "00000000-0000-0000-0000-000000000003"
tenant_id           = "00000000-0000-0000-0000-000000000000"
env                 = "UAT"
tla                 = "azr"
business_unit       = "INFR"
cost_center         = "0000"
location            = "centralus"

# Subnet whose connectivity is under test.
subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000003/resourceGroups/CUS-HUB-U-NET-RG/providers/Microsoft.Network/virtualNetworks/CUS-HUB-U-VNET/subnets/InfoBlox"

# Private-link test target; remove the block to skip it.
cognitive_service = {
  kind                         = "CognitiveServices"
  sku_name                     = "S0"
  vnet_name                    = "CUS-HUB-U-VNET"
  vnet_resource_group_name     = "CUS-HUB-U-NET-RG"
  private_endpoint_subnet_name = "PrivateLink"
}
