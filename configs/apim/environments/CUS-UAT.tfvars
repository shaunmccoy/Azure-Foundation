subscription_id     = "00000000-0000-0000-0000-000000000203"
hub_subscription_id = "00000000-0000-0000-0000-000000000003"
tenant_id           = "00000000-0000-0000-0000-000000000000"

org_code      = "org"
env           = "UAT"
tla           = "API"
business_unit = "API"
cost_center   = "0000"
location      = "centralus"

publisher_name  = "Example Organisation"
publisher_email = "api-platform@example.com"

# APIManagement subnet created by configs/spoke (environments/API/CUS-UAT.tfvars).
apim_subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000203/resourceGroups/CUS-API-U-NET-RG/providers/Microsoft.Network/virtualNetworks/CUS-API-U-VNET/subnets/APIManagement"

# Certificates and secrets come from the spoke INFRA vault.
key_vault_ids = {
  infra = "/subscriptions/00000000-0000-0000-0000-000000000203/resourceGroups/CUS-API-U-KEYVAULT-RG/providers/Microsoft.KeyVault/vaults/CUS-API-U-INFRA-KV"
}

gateway_custom_domains = [
  {
    host_name                = "api.uat.example.com"
    key_vault_certificate_id = "https://cus-api-u-infra-kv.vault.azure.net/secrets/api-uat-example-com"
    default_ssl_binding      = true
  },
]

# Internal host names for the regional gateways, in a private zone hosted by the production hub.
private_dns_records = {
  zone_id       = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/CUS-HUB-P-PRIVATEDNS-RG/providers/Microsoft.Network/privateDnsZones/internal.example.com"
  record_prefix = "api-uat"
}

alert_action_group_id = "/subscriptions/00000000-0000-0000-0000-000000000203/resourceGroups/CUS-API-U-ALERTS-RG/providers/Microsoft.Insights/actionGroups/CUS-UAT - L1 EMAIL ALERTS"

# UAT: Premium so behaviour matches production, but a single unit in one region.
sku_tier = "Premium"
capacity = 1
zones    = []

# Service-wide policy applied to every API.
global_policy_file = "policies/global.xml"

# --- APIs on the gateway -------------------------------------------------------------------
# Document Index: two HTTP-triggered functions in the application team's Function App.
# Consumers call https://api.uat.example.com/document-index/<operation>.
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
      url             = "https://org-cus-api-u-docindex-func.azurewebsites.net/api"
      function_app_id = "/subscriptions/00000000-0000-0000-0000-000000000203/resourceGroups/CUS-API-U-DOCINDEX-RG/providers/Microsoft.Web/sites/org-cus-api-u-docindex-func"
    }

    # The gateway authenticates with its managed identity; the Function App admits only that identity.
    backend_auth = {
      type     = "managed_identity"
      resource = "api://org-document-index-uat"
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

    key_vault_id = "/subscriptions/00000000-0000-0000-0000-000000000203/resourceGroups/CUS-API-U-KEYVAULT-RG/providers/Microsoft.KeyVault/vaults/CUS-API-U-INFRA-KV"
  }
}
