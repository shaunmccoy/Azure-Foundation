subscription_id     = "00000000-0000-0000-0000-000000000103"
hub_subscription_id = "00000000-0000-0000-0000-000000000003"
tenant_id           = "00000000-0000-0000-0000-000000000000"

org_code      = "org"
env           = "UAT"
tla           = "SPK"
business_unit = "BU1"
cost_center   = "0000"
location      = "centralus"

alert_email_group = "azure-alerts@example.com"

# Central private DNS zones are hosted by the production hub.
private_dns_subscription_id     = "00000000-0000-0000-0000-000000000001"
private_dns_resource_group_name = "CUS-HUB-P-PRIVATEDNS-RG"

vnet_cidr = ["10.102.84.0/22"]

subnets = {
  Management   = { address_prefixes = ["10.102.84.0/27"] }
  DevOpsAgents = { address_prefixes = ["10.102.84.32/27"] }
  Application  = { address_prefixes = ["10.102.84.64/27"] }
  Database     = { address_prefixes = ["10.102.84.96/27"] }
  Web          = { address_prefixes = ["10.102.84.128/27"] }
  Tools        = { address_prefixes = ["10.102.84.160/27"] }
  PrivateLink  = { address_prefixes = ["10.102.87.0/24"] }
}

# The hub DNS appliances.
dns_servers = ["10.102.64.36", "10.102.64.37"]

black_hole_route_cidrs = [
  "10.102.0.0/18",   # DEV
  "10.102.128.0/18", # LAB
  "10.100.0.0/16",   # PROD
  "10.101.0.0/16",   # PRODDR
]
