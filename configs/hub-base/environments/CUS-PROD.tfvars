subscription_id     = "00000000-0000-0000-0000-000000000001"
hub_subscription_id = "00000000-0000-0000-0000-000000000001"
tenant_id           = "00000000-0000-0000-0000-000000000000"

org_code      = "org"
env           = "PROD"
tla           = "HUB"
business_unit = "INFR"
cost_center   = "0000"
location      = "centralus"

alert_email_group = "azure-alerts@example.com"

vnet_cidr = ["10.100.64.0/20"]

subnets = {
  ActiveDirectory     = { address_prefixes = ["10.100.64.0/27"] }
  InfoBlox            = { address_prefixes = ["10.100.64.32/27"] }
  Management          = { address_prefixes = ["10.100.64.64/27"] }
  DevOpsAgents        = { address_prefixes = ["10.100.64.96/27"] }
  AppGateway          = { address_prefixes = ["10.100.65.0/24"] } # Application Gateway v2 wants a /24
  "Firewall-External" = { address_prefixes = ["10.100.77.0/26"] }
  "Firewall-Internal" = { address_prefixes = ["10.100.77.64/26"] }
  PrivateLink         = { address_prefixes = ["10.100.78.0/24"] }
  GatewaySubnet       = { address_prefixes = ["10.100.79.224/27"] }
}

subnets_with_udrs = ["ActiveDirectory", "InfoBlox", "Management", "PrivateLink"]

dns_servers = ["10.100.64.36", "10.100.64.37"]

# Destinations allowed straight to the Internet. Replace with the current published ranges.
internet_route_cidrs = [
  "13.107.6.0/24",  # Azure DevOps
  "13.107.9.0/24",  # Azure DevOps
  "13.107.42.0/24", # Azure DevOps
  "13.107.43.0/24", # Azure DevOps
]

black_hole_route_cidrs = [
  "10.102.0.0/18",   # DEV
  "10.102.64.0/18",  # UAT
  "10.102.128.0/18", # LAB
]

expressroute_gateway_sku           = "ErGw2AZ"
express_route_circuit_id           = "/subscriptions/00000000-0000-0000-0000-000000000011/resourceGroups/CUS-HUB-P-EXPRESSROUTE-RG/providers/Microsoft.Network/expressRouteCircuits/CUS-HUB-P-EXPRESSROUTE-CIRCUIT"
express_route_secondary_circuit_id = "/subscriptions/00000000-0000-0000-0000-000000000012/resourceGroups/EU2-HUB-R-EXPRESSROUTE-RG/providers/Microsoft.Network/expressRouteCircuits/EU2-HUB-R-EXPRESSROUTE-CIRCUIT"
# Authorization keys are secrets: set TF_VAR_express_route_authorization_key and
# TF_VAR_express_route_secondary_authorization_key from the pipeline's secret store.

# Images stay pullable if Central US is down.
acr_georeplication_locations = ["eastus2"]

# Central private DNS zones are hosted by the production hub.
private_dns_subscription_id     = "00000000-0000-0000-0000-000000000001"
private_dns_resource_group_name = "CUS-HUB-P-PRIVATEDNS-RG"

# This hub hosts the zones and links every other hub virtual network to them.
private_dns_zones = [
  "internal.example.com", # internal API host names (configs/apim)
  "privatelink.afs.azure.net",
  "privatelink.agentsvc.azure-automation.net",
  "privatelink.api.azureml.ms",
  "privatelink.azconfig.io",
  "privatelink.azure-api.net",
  "privatelink.azure-devices.net",
  "privatelink.azurecr.io",
  "privatelink.azurewebsites.net",
  "privatelink.blob.core.windows.net",
  "privatelink.centralus.azmk8s.io",
  "privatelink.centralus.backup.windowsazure.com",
  "privatelink.cognitiveservices.azure.com",
  "privatelink.database.windows.net",
  "privatelink.datafactory.azure.net",
  "privatelink.dfs.core.windows.net",
  "privatelink.eastus2.azmk8s.io",
  "privatelink.eastus2.backup.windowsazure.com",
  "privatelink.eventgrid.azure.net",
  "privatelink.file.core.windows.net",
  "privatelink.gremlin.cosmos.azure.com",
  "privatelink.mariadb.database.azure.com",
  "privatelink.monitor.azure.com",
  "privatelink.mysql.database.azure.com",
  "privatelink.ods.opinsights.azure.com",
  "privatelink.oms.opinsights.azure.com",
  "privatelink.postgres.database.azure.com",
  "privatelink.queue.core.windows.net",
  "privatelink.redis.cache.windows.net",
  "privatelink.search.windows.net",
  "privatelink.service.signalr.net",
  "privatelink.servicebus.windows.net",
  "privatelink.table.core.windows.net",
  "privatelink.table.cosmos.azure.com",
  "privatelink.vaultcore.azure.net",
  "privatelink.web.core.windows.net",
]

private_dns_linked_vnet_ids = {
  "eu2-hub-r-vnet" = "/subscriptions/00000000-0000-0000-0000-000000000002/resourceGroups/EU2-HUB-R-NET-RG/providers/Microsoft.Network/virtualNetworks/EU2-HUB-R-VNET"
  "cus-hub-u-vnet" = "/subscriptions/00000000-0000-0000-0000-000000000003/resourceGroups/CUS-HUB-U-NET-RG/providers/Microsoft.Network/virtualNetworks/CUS-HUB-U-VNET"
  "cus-hub-d-vnet" = "/subscriptions/00000000-0000-0000-0000-000000000004/resourceGroups/CUS-HUB-D-NET-RG/providers/Microsoft.Network/virtualNetworks/CUS-HUB-D-VNET"
  "cus-hub-x-vnet" = "/subscriptions/00000000-0000-0000-0000-000000000005/resourceGroups/CUS-HUB-X-NET-RG/providers/Microsoft.Network/virtualNetworks/CUS-HUB-X-VNET"
}
