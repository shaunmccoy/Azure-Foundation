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
    host_name                = "api.example.com"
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
      url             = "https://org-cus-api-p-docindex-func.azurewebsites.net/api"
      function_app_id = "/subscriptions/00000000-0000-0000-0000-000000000201/resourceGroups/CUS-API-P-DOCINDEX-RG/providers/Microsoft.Web/sites/org-cus-api-p-docindex-func"
    }

    # The East US 2 gateway calls the Function App in its own region.
    regional_backends = {
      "East US 2" = {
        url             = "https://org-eu2-api-r-docindex-func.azurewebsites.net/api"
        function_app_id = "/subscriptions/00000000-0000-0000-0000-000000000201/resourceGroups/EU2-API-R-DOCINDEX-RG/providers/Microsoft.Web/sites/org-eu2-api-r-docindex-func"
      }
    }

    # The gateway authenticates with its managed identity; the Function App admits only that identity.
    backend_auth = {
      type     = "managed_identity"
      resource = "api://org-document-index-prod"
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

    key_vault_id = "/subscriptions/00000000-0000-0000-0000-000000000201/resourceGroups/CUS-API-P-KEYVAULT-RG/providers/Microsoft.KeyVault/vaults/CUS-API-P-INFRA-KV"
  }
}
