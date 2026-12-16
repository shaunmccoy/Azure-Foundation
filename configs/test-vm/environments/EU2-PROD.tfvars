hub_subscription_id = "00000000-0000-0000-0000-000000000002"
subscription_id     = "00000000-0000-0000-0000-000000000002"
tenant_id           = "00000000-0000-0000-0000-000000000000"
env                 = "PRODDR"
tla                 = "azr"
business_unit       = "INFR"
cost_center         = "0000"
location            = "eastus2"

# Subnet whose connectivity is under test.
subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000002/resourceGroups/EU2-HUB-R-NET-RG/providers/Microsoft.Network/virtualNetworks/EU2-HUB-R-VNET/subnets/InfoBlox"

# Private-link test target; remove the block to skip it.
cognitive_service = {
  kind                         = "CognitiveServices"
  sku_name                     = "S0"
  vnet_name                    = "EU2-HUB-R-VNET"
  vnet_resource_group_name     = "EU2-HUB-R-NET-RG"
  private_endpoint_subnet_name = "PrivateLink"
}
