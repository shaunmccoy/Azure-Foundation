hub_subscription_id = "00000000-0000-0000-0000-000000000001"
subscription_id     = "00000000-0000-0000-0000-000000000001"
tenant_id           = "00000000-0000-0000-0000-000000000000"
env                 = "PROD"
tla                 = "azr"
business_unit       = "INFR"
cost_center         = "0000"
location            = "centralus"

# Subnet whose connectivity is under test.
subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/CUS-HUB-P-NET-RG/providers/Microsoft.Network/virtualNetworks/CUS-HUB-P-VNET/subnets/InfoBlox"

# Private-link test target; remove the block to skip it.
cognitive_service = {
  kind                         = "CognitiveServices"
  sku_name                     = "S0"
  vnet_name                    = "CUS-HUB-P-VNET"
  vnet_resource_group_name     = "CUS-HUB-P-NET-RG"
  private_endpoint_subnet_name = "PrivateLink"
}
