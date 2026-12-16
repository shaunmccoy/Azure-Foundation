subscription_id     = "00000000-0000-0000-0000-000000000204"
hub_subscription_id = "00000000-0000-0000-0000-000000000004"
tenant_id           = "00000000-0000-0000-0000-000000000000"

org_code      = "org"
env           = "DEV"
tla           = "API"
business_unit = "API"
cost_center   = "0000"
location      = "centralus"

publisher_name  = "Example Organisation"
publisher_email = "api-platform@example.com"

# APIManagement subnet created by configs/spoke (environments/API/CUS-DEV.tfvars).
apim_subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000204/resourceGroups/CUS-API-D-NET-RG/providers/Microsoft.Network/virtualNetworks/CUS-API-D-VNET/subnets/APIManagement"

# Certificates and secrets come from the spoke INFRA vault.
key_vault_ids = {
  infra = "/subscriptions/00000000-0000-0000-0000-000000000204/resourceGroups/CUS-API-D-KEYVAULT-RG/providers/Microsoft.KeyVault/vaults/CUS-API-D-INFRA-KV"
}

gateway_custom_domains = [
  {
    host_name                = "api.dev.example.com"
    key_vault_certificate_id = "https://cus-api-d-infra-kv.vault.azure.net/secrets/api-dev-example-com"
    default_ssl_binding      = true
  },
]

# Internal host names for the regional gateways, in a private zone hosted by the production hub.
private_dns_records = {
  zone_id       = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/CUS-HUB-P-PRIVATEDNS-RG/providers/Microsoft.Network/privateDnsZones/internal.example.com"
  record_prefix = "api-dev"
}

alert_action_group_id = "/subscriptions/00000000-0000-0000-0000-000000000204/resourceGroups/CUS-API-D-ALERTS-RG/providers/Microsoft.Insights/actionGroups/CUS-DEV - L1 EMAIL ALERTS"

# Development: Developer tier. No SLA, no zones, single region.
sku_tier = "Developer"
capacity = 1
zones    = []

application_insights_sampling_percentage = 100
delete_lock_enabled                      = false

# Service-wide policy applied to every API.
global_policy_file = "policies/global.xml"

# --- APIs on the gateway -------------------------------------------------------------------
# Document Index: two HTTP-triggered functions in the application team's Function App.
# Consumers call https://api.dev.example.com/document-index/<operation>.
function_apis = {
  document-index = {
    display_name = "Document Index"
    description  = "Status of document index scans and uploads."
    path         = "document-index"

    operations = {
      DocumentIndexScanStatus   = { method = "GET", description = "Status of a document index scan." }
      DocumentIndexUploadStatus = { method = "GET", description = "Status of a document index upload." }
    }

    backend = {
      url             = "https://org-cus-api-d-docindex-func.azurewebsites.net/api"
      function_app_id = "/subscriptions/00000000-0000-0000-0000-000000000204/resourceGroups/CUS-API-D-DOCINDEX-RG/providers/Microsoft.Web/sites/org-cus-api-d-docindex-func"
    }

    # The gateway authenticates with its managed identity; the Function App admits only that identity.
    backend_auth = {
      type     = "managed_identity"
      resource = "api://org-document-index-dev"
    }
  }
}

# One subscription key per consuming system.
api_products = {
  document-index-consumers = {
    display_name = "Document Index consumers"
    description  = "Systems allowed to call the Document Index API."
    apis         = ["document-index"]

    subscriptions = {
      mulesoft = "MuleSoft integration platform"
    }

    key_vault_id = "/subscriptions/00000000-0000-0000-0000-000000000204/resourceGroups/CUS-API-D-KEYVAULT-RG/providers/Microsoft.KeyVault/vaults/CUS-API-D-INFRA-KV"
  }
}
