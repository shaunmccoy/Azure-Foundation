# Deployed once, into the primary production hub subscription.
subscription_id     = "00000000-0000-0000-0000-000000000001"
hub_subscription_id = "00000000-0000-0000-0000-000000000001"
tenant_id           = "00000000-0000-0000-0000-000000000000"

org_code      = "org"
env           = "PROD"
tla           = "HUB"
business_unit = "INFR"
cost_center   = "0000"
location      = "centralus"

# api.example.com CNAME org-api-prod.trafficmanager.net
dns_relative_name = "org-api-prod"

# Priority = Central US serves everything, East US 2 takes over on failure.
# Switch to Performance to serve each client from its nearest healthy region.
routing_method = "Priority"

endpoints = {
  centralus = {
    public_ip_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/CUS-HUB-P-APP-GATEWAY-RG/providers/Microsoft.Network/publicIPAddresses/CUS-HUB-P-APP-GATEWAY-PUBLIC-IP"
    priority     = 1
  }
  eastus2 = {
    public_ip_id = "/subscriptions/00000000-0000-0000-0000-000000000002/resourceGroups/EU2-HUB-R-APP-GATEWAY-RG/providers/Microsoft.Network/publicIPAddresses/EU2-HUB-R-APP-GATEWAY-PUBLIC-IP"
    priority     = 2
  }
}

health_probe = {
  host_header = "api.example.com"
}

alert_action_group_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/CUS-HUB-P-ALERTS-RG/providers/Microsoft.Insights/actionGroups/CUS-PROD - L1 EMAIL ALERTS"
