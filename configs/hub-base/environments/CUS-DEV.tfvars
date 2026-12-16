subscription_id     = "00000000-0000-0000-0000-000000000004"
hub_subscription_id = "00000000-0000-0000-0000-000000000004"
tenant_id           = "00000000-0000-0000-0000-000000000000"

org_code      = "org"
env           = "DEV"
tla           = "HUB"
business_unit = "INFR"
cost_center   = "0000"
location      = "centralus"

alert_email_group = "azure-alerts@example.com"

vnet_cidr = ["10.102.0.0/20"]

subnets = {
  ActiveDirectory     = { address_prefixes = ["10.102.0.0/27"] }
  InfoBlox            = { address_prefixes = ["10.102.0.32/27"] }
  Management          = { address_prefixes = ["10.102.0.64/27"] }
  DevOpsAgents        = { address_prefixes = ["10.102.0.96/27"] }
  AppGateway          = { address_prefixes = ["10.102.1.0/24"] } # Application Gateway v2 wants a /24
  "Firewall-External" = { address_prefixes = ["10.102.13.0/26"] }
  "Firewall-Internal" = { address_prefixes = ["10.102.13.64/26"] }
  PrivateLink         = { address_prefixes = ["10.102.14.0/24"] }
  GatewaySubnet       = { address_prefixes = ["10.102.15.224/27"] }
}

subnets_with_udrs = ["ActiveDirectory", "InfoBlox", "Management", "DevOpsAgents", "PrivateLink"]

dns_servers = ["10.102.0.36", "10.102.0.37"]

# Destinations allowed straight to the Internet. Replace with the current published ranges.
internet_route_cidrs = [
  "13.107.6.0/24",  # Azure DevOps
  "13.107.9.0/24",  # Azure DevOps
  "13.107.42.0/24", # Azure DevOps
  "13.107.43.0/24", # Azure DevOps
]

black_hole_route_cidrs = [
  "10.102.64.0/18",  # UAT
  "10.102.128.0/18", # LAB
  "10.100.0.0/16",   # PROD
  "10.101.0.0/16",   # PRODDR
]

expressroute_gateway_sku = "ErGw1AZ"

# Central private DNS zones are hosted by the production hub.
private_dns_subscription_id     = "00000000-0000-0000-0000-000000000001"
private_dns_resource_group_name = "CUS-HUB-P-PRIVATEDNS-RG"
