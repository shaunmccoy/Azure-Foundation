subscription_id     = "00000000-0000-0000-0000-000000000204"
hub_subscription_id = "00000000-0000-0000-0000-000000000004"
tenant_id           = "00000000-0000-0000-0000-000000000000"

org_code      = "org"
env           = "DEV"
tla           = "API"
business_unit = "API"
cost_center   = "0000"
location      = "centralus"

alert_email_group = "azure-alerts@example.com"

# Central private DNS zones are hosted by the production hub.
private_dns_subscription_id     = "00000000-0000-0000-0000-000000000001"
private_dns_resource_group_name = "CUS-HUB-P-PRIVATEDNS-RG"

vnet_cidr = ["10.102.32.0/22"]

subnets = {
  Management   = { address_prefixes = ["10.102.32.0/27"] }
  DevOpsAgents = { address_prefixes = ["10.102.32.32/27"] }
  Database     = { address_prefixes = ["10.102.32.128/28"] }
  Tools        = { address_prefixes = ["10.102.32.160/27"] }

  # App Service VNet integration subnets.
  Application = {
    address_prefixes  = ["10.102.32.64/26"]
    delegation        = "Microsoft.Web/serverFarms"
    service_endpoints = ["Microsoft.ServiceBus", "Microsoft.Storage", "Microsoft.Web"]
  }
  Web = {
    address_prefixes  = ["10.102.32.144/28"]
    delegation        = "Microsoft.Web/serverFarms"
    service_endpoints = ["Microsoft.Storage", "Microsoft.Web"]
  }

  # Dedicated API Management subnet: no delegation, /27 so zone-redundant units can scale and upgrade.
  APIManagement = {
    address_prefixes  = ["10.102.32.192/27"]
    service_endpoints = ["Microsoft.EventHub", "Microsoft.KeyVault", "Microsoft.ServiceBus", "Microsoft.Sql", "Microsoft.Storage"]
  }

  CacheForRedis = { address_prefixes = ["10.102.33.0/24"] }
  AppGateway    = { address_prefixes = ["10.102.34.0/24"] }
  PrivateLink   = { address_prefixes = ["10.102.35.0/24"] }
}

subnets_with_default_udr = ["Management", "Application", "Database", "Tools", "PrivateLink"]

# These services need a default route of Internet to reach their Azure control planes.
additional_route_tables = {
  APIMANAGEMENT = { subnets = ["APIManagement"] }
  CACHEFORREDIS = { subnets = ["CacheForRedis"] }
  DEVOPS = {
    subnets = ["DevOpsAgents", "AppGateway"]
    internet_route_cidrs = [
      "13.107.6.0/24",  # Azure DevOps
      "13.107.9.0/24",  # Azure DevOps
      "13.107.42.0/24", # Azure DevOps
      "13.107.43.0/24", # Azure DevOps
    ]
  }
}

redis_subnet_name = "CacheForRedis"

# The hub DNS appliances.
dns_servers = ["10.102.0.36", "10.102.0.37"]

black_hole_route_cidrs = [
  "10.102.64.0/18",  # UAT
  "10.102.128.0/18", # LAB
  "10.100.0.0/16",   # PROD
  "10.101.0.0/16",   # PRODDR
]

# Scale-set build agents (development only). scaleset_pat_token comes from TF_VAR_scaleset_pat_token.
# agent_scaleset = {
#   image_id            = "/subscriptions/00000000-0000-0000-0000-000000000005/resourceGroups/CUS-HUB-X-IMAGEGALLERY-RG/providers/Microsoft.Compute/galleries/CUSHUBXIMAGEGALLERY/images/DevOps-Agent-Ubuntu"
#   ssh_public_key      = "ssh-rsa AAAA... build-agents"
#   devops_url          = "https://dev.azure.com/example-org"
#   devops_project_name = "example-project"
#   pool_name           = "DEV-API-SCALESET-POOL"
# }

# Private endpoints for workload resources. The Document Index Function App is called only by
# API Management (configs/apim); its public network access is off.
private_endpoints = {
  docindex-func = {
    resource_id      = "/subscriptions/00000000-0000-0000-0000-000000000204/resourceGroups/CUS-API-D-DOCINDEX-RG/providers/Microsoft.Web/sites/org-cus-api-d-docindex-func" # TBD: real Function App resource ID
    subresource      = "sites"
    private_dns_zone = "privatelink.azurewebsites.net"
  }
}

# Network rules. The one flow this integration needs is stated explicitly: API Management to
# the private endpoints on 443.
# TBD: the other systems that reach the private endpoints in this subnet (build agents, apps,
# on-premises ranges) have not been listed, so no deny rule is added yet and traffic from
# inside the virtual network is still allowed by Azure's default rules.
subnet_nsg_rules = {
  PrivateLink = {
    Allow-ApiManagement-To-PrivateEndpoints = {
      priority                     = 200
      direction                    = "Inbound"
      access                       = "Allow"
      protocol                     = "Tcp"
      source_address_prefixes      = ["10.102.32.192/27"]
      destination_address_prefixes = ["10.102.35.0/24"]
      destination_port_ranges      = ["443"]
      description                  = "API Management gateway to Function App private endpoints"
    }
  }
}
