subscription_id     = "00000000-0000-0000-0000-000000000002"
hub_subscription_id = "00000000-0000-0000-0000-000000000002"
tenant_id           = "00000000-0000-0000-0000-000000000000"

org_code      = "org"
env           = "PRODDR"
tla           = "HUB"
business_unit = "INFR"
cost_center   = "0000"
location      = "eastus2"

alert_email_group = "azure-alerts@example.com"

vnet_cidr = ["10.101.64.0/20"]

subnets = {
  ActiveDirectory     = { address_prefixes = ["10.101.64.0/27"] }
  InfoBlox            = { address_prefixes = ["10.101.64.32/27"] }
  Management          = { address_prefixes = ["10.101.64.64/27"] }
  DevOpsAgents        = { address_prefixes = ["10.101.64.96/27"] }
  AppGateway          = { address_prefixes = ["10.101.65.0/24"] } # Application Gateway v2 wants a /24
  "Firewall-External" = { address_prefixes = ["10.101.77.0/26"] }
  "Firewall-Internal" = { address_prefixes = ["10.101.77.64/26"] }
  PrivateLink         = { address_prefixes = ["10.101.78.0/24"] }
  GatewaySubnet       = { address_prefixes = ["10.101.79.224/27"] }
}

subnets_with_udrs = ["ActiveDirectory", "InfoBlox", "Management", "PrivateLink"]

dns_servers = ["10.101.64.36", "10.101.64.37"]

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

# The regional circuit is primary here; the Central US circuit is the fallback.
expressroute_gateway_sku           = "ErGw2AZ"
express_route_circuit_id           = "/subscriptions/00000000-0000-0000-0000-000000000012/resourceGroups/EU2-HUB-R-EXPRESSROUTE-RG/providers/Microsoft.Network/expressRouteCircuits/EU2-HUB-R-EXPRESSROUTE-CIRCUIT"
express_route_secondary_circuit_id = "/subscriptions/00000000-0000-0000-0000-000000000011/resourceGroups/CUS-HUB-P-EXPRESSROUTE-RG/providers/Microsoft.Network/expressRouteCircuits/CUS-HUB-P-EXPRESSROUTE-CIRCUIT"

acr_georeplication_locations = ["centralus"]

# Central private DNS zones are hosted by the production hub.
private_dns_subscription_id     = "00000000-0000-0000-0000-000000000001"
private_dns_resource_group_name = "CUS-HUB-P-PRIVATEDNS-RG"
