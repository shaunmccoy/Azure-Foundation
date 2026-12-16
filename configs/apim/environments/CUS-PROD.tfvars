subscription_id     = "00000000-0000-0000-0000-000000000201"
hub_subscription_id = "00000000-0000-0000-0000-000000000001"
tenant_id           = "00000000-0000-0000-0000-000000000000"

org_code      = "org"
env           = "PROD"
tla           = "API"
business_unit = "API"
cost_center   = "0000"
location      = "centralus"

publisher_name  = "Example Organisation"
publisher_email = "api-platform@example.com"

# APIManagement subnet created by configs/spoke (environments/API/CUS-PROD.tfvars).
apim_subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000201/resourceGroups/CUS-API-P-NET-RG/providers/Microsoft.Network/virtualNetworks/CUS-API-P-VNET/subnets/APIManagement"

# Certificates and secrets come from the spoke INFRA vault.
key_vault_ids = {
  infra = "/subscriptions/00000000-0000-0000-0000-000000000201/resourceGroups/CUS-API-P-KEYVAULT-RG/providers/Microsoft.KeyVault/vaults/CUS-API-P-INFRA-KV"
}

gateway_custom_domains = [
  {
    host_name                = "api.example.com" # TBD: real gateway host name
    key_vault_certificate_id = "https://cus-api-p-infra-kv.vault.azure.net/secrets/api-example-com"
    default_ssl_binding      = true
  },
]

# Internal host names for the regional gateways, in a private zone hosted by the production hub.
private_dns_records = {
  zone_id       = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/CUS-HUB-P-PRIVATEDNS-RG/providers/Microsoft.Network/privateDnsZones/internal.example.com"
  record_prefix = "api"
}

alert_action_group_id = "/subscriptions/00000000-0000-0000-0000-000000000201/resourceGroups/CUS-API-P-ALERTS-RG/providers/Microsoft.Insights/actionGroups/CUS-PROD - L1 EMAIL ALERTS"

# Production: Premium, three units across three zones in each region.
sku_tier = "Premium"
capacity = 3
zones    = ["1", "2", "3"]

# East US 2 gateway. Its subnet is the APIManagement subnet of the East US 2 API spoke, which
# is deployed into this same subscription (environments/API/EU2-PROD.tfvars in configs/spoke).
additional_regions = {
  eastus2 = {
    subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000201/resourceGroups/EU2-API-R-NET-RG/providers/Microsoft.Network/virtualNetworks/EU2-API-R-VNET/subnets/APIManagement"
    capacity  = 3
    zones     = ["1", "2", "3"]
  }
}

# Service-wide policy applied to every API.
global_policy_file = "policies/global.xml"

# --- APIs on the gateway -------------------------------------------------------------------
# Document Index: two HTTP-triggered functions in the application team's Function App.
# Consumers call https://api.example.com/document-index/<operation>.
# Lines marked TBD hold placeholders or undecided settings; see docs/API-INTEGRATION.md.
function_apis = {
  document-index = {
    display_name = "Document Index"
    description  = "Status of document index scans and uploads."
    path         = "document-index" # TBD: confirm the API path with the application team

    operations = {
      DocumentIndexScanStatus   = { method = "GET", description = "Status of a document index scan." }   # TBD: confirm HTTP method
      DocumentIndexUploadStatus = { method = "GET", description = "Status of a document index upload." } # TBD: confirm HTTP method
    }

    backend = {
      url             = "https://org-cus-api-p-docindex-func.azurewebsites.net/api"                                                                                          # TBD: real Function App host name
      function_app_id = "/subscriptions/00000000-0000-0000-0000-000000000201/resourceGroups/CUS-API-P-DOCINDEX-RG/providers/Microsoft.Web/sites/org-cus-api-p-docindex-func" # TBD: real Function App resource ID
    }

    # The East US 2 gateway calls the Function App in its own region.
    regional_backends = {
      "East US 2" = {
        url             = "https://org-eu2-api-r-docindex-func.azurewebsites.net/api"                                                                                          # TBD: real Function App host name
        function_app_id = "/subscriptions/00000000-0000-0000-0000-000000000201/resourceGroups/EU2-API-R-DOCINDEX-RG/providers/Microsoft.Web/sites/org-eu2-api-r-docindex-func" # TBD: real Function App resource ID
      }
    }

    # TBD: gateway-to-Function-App authentication is a required integration decision that has
    # not been made. "none" adds no credential. The options the module supports are
    # managed_identity (needs the Function App's application ID URI) and function_key (needs a
    # named value backed by an approved secret store).
    backend_auth = { type = "none" }
  }
}

# Who may call the APIs. API Management issues one subscription key per consuming system.
# TBD: whether consumers must also present a token (and from which issuer), and how subscription
# keys are handed to each consumer, are integration decisions that have not been made.
api_products = {
  document-index-consumers = {
    display_name = "Document Index consumers"
    description  = "Systems allowed to call the Document Index API."
    apis         = ["document-index"]

    subscriptions = {
      mulesoft = "MuleSoft integration platform"
    }
  }
}
