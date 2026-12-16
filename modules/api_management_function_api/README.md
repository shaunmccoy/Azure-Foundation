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
  backend_auth      = { type = "none" }

  diagnostics_enabled  = true
  diagnostic_logger_id = module.api_management.application_insights_logger_id
}
```

A consumer then calls `https://<gateway>/document-index/DocumentIndexScanStatus` with its
subscription key, and the gateway forwards to `<backend url>/DocumentIndexScanStatus`.

Notes:

- `backend_auth` is a decision for each integration, and the module does not pick one: `none`
  adds no credential, `managed_identity` gets a token for the Function App's application ID
  URI, `function_key` sends the `x-functions-key` header from a named value.
- The Function App should have public network access off and a private endpoint.
- Failures are traced to Application Insights: gateway errors with their source, reason and
  policy location, and backend 5xx answers with the start of the response. Credential-looking
  values are replaced with `***` first; diagnostics mask credential headers and query
  parameters and do not log bodies. Set `failure_logging = null` to turn the traces off.
- The circuit breaker stops calls to a failing Function App for a minute after ten server errors
  within a minute; set `circuit_breaker = null` to turn it off.
- Grant access to consumers with `modules/api_management_product`.
