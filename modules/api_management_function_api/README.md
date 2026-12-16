# api_management_function_api

Publishes HTTP-triggered functions of an Azure Function App as one API in API Management:
a backend per region, the API, one operation per function, and the policy that routes and
authenticates calls.

```hcl
module "document_index" {
  source = "../../modules/api_management_function_api"

  name                = "document-index"
  api_management_name = module.api_management.name
  resource_group_name = azurerm_resource_group.apim.name
  path                = "document-index"

  operations = {
    DocumentIndexScanStatus   = { method = "GET" }
    DocumentIndexUploadStatus = { method = "GET" }
  }

  backend           = { url = "https://org-cus-api-p-docindex-func.azurewebsites.net/api" }
  regional_backends = { "East US 2" = { url = "https://org-eu2-api-r-docindex-func.azurewebsites.net/api" } }
  backend_auth      = { type = "managed_identity", resource = "api://document-index-functions" }
}
```

A consumer then calls `https://<gateway>/document-index/DocumentIndexScanStatus` with its
subscription key, and the gateway forwards to `<backend url>/DocumentIndexScanStatus`.

Notes:

- The Function App should accept calls only from the gateway: a private endpoint, plus Entra ID
  authentication that admits the API Management identity.
- With `function_key`, store the key in Key Vault and expose it through the service's named values.
- The circuit breaker stops calls to a failing Function App for a minute after ten server errors
  within a minute; set `circuit_breaker = null` to turn it off.
- Grant access to consumers with `modules/api_management_product`.
