# API integration: API Management and Function Apps

How consumers such as MuleSoft reach Azure Function App endpoints through the API Management
gateway, and how that is defined per environment. All names below are placeholders.

```
MuleSoft / other consumers
        |  HTTPS + subscription key
        v
Traffic Manager -> Application Gateway (WAF)        configs/global-ingress, configs/hub-appgateway
        |
        v
API Management gateway                              configs/apim
  API "document-index", product "document-index-consumers"
        |  HTTPS + managed identity, private endpoint
        v
Function App: DocumentIndexScanStatus, DocumentIndexUploadStatus
```

## APIs in scope

| API | Operation | Method | Gateway route | Function |
| --- | --- | --- | --- | --- |
| Document Index | `DocumentIndexScanStatus` | GET | `/document-index/DocumentIndexScanStatus` | `/api/DocumentIndexScanStatus` |
| Document Index | `DocumentIndexUploadStatus` | GET | `/document-index/DocumentIndexUploadStatus` | `/api/DocumentIndexUploadStatus` |

The methods are assumptions; set each operation's `method` to what the function accepts.

## Environments

| Environment | Gateway (placeholder) | Function App (placeholder) | Variable file |
| --- | --- | --- | --- |
| Development | `api.dev.example.com` | `org-cus-api-d-docindex-func` | `configs/apim/environments/CUS-DEV.tfvars` |
| UAT | `api.uat.example.com` | `org-cus-api-u-docindex-func` | `configs/apim/environments/CUS-UAT.tfvars` |
| Production, Central US | `api.example.com` | `org-cus-api-p-docindex-func` | `configs/apim/environments/CUS-PROD.tfvars` |
| Production, East US 2 | `api.example.com` | `org-eu2-api-r-docindex-func` | same file, `regional_backends` |

The route-to-endpoint mapping is data, not code: `function_apis` and `api_products` in each
variable file. The offline tests fail if a variable file points at another environment's
Function App or if a gateway region has no Function App of its own.

## How a call flows

1. The consumer calls `https://<gateway>/document-index/DocumentIndexScanStatus` with the header `Ocp-Apim-Subscription-Key`.
2. The gateway checks the key against the `document-index-consumers` product. Each consumer has its own key.
3. The API policy picks the Function App for the gateway's region, gets a token for it with the gateway's managed identity, and forwards the call.
4. A circuit breaker stops calls to a Function App that keeps returning server errors, for one minute.
5. The request is traced end to end in Application Insights with a correlation ID.

## Who does what

| Team | Provides |
| --- | --- |
| API platform | API, operations, policy, product and subscriptions (`configs/apim`); the gateway identity's principal ID (output `identity`) |
| Application | The Function App and its functions; Entra ID authentication on the app that admits the gateway identity; the application ID URI used as `backend_auth.resource` |
| Infrastructure / network | Private endpoint for the Function App and its `privatelink.azurewebsites.net` record; DNS forwarding from the hub; firewall or NSG rules between the API Management subnet and the endpoint |
| Consumer (MuleSoft) | Calls the gateway host name; stores the subscription key from Key Vault secret `apim-document-index-consumers-mulesoft` |

## Validating an environment

Run these after `terraform apply`, from a machine that can reach the gateway.

Health of the gateway itself:

```bash
curl -i https://api.dev.example.com/status-0123456789abcdef
```

A call without a key must be refused with 401:

```bash
curl -i https://api.dev.example.com/document-index/DocumentIndexScanStatus
```

A call with the consumer's key must reach the function:

```bash
curl -i -H "Ocp-Apim-Subscription-Key: $APIM_KEY" https://api.dev.example.com/document-index/DocumentIndexScanStatus
```

Then check that:

* the Function App refuses a direct call that does not come through the gateway
* the call appears in Application Insights with the same correlation ID at the gateway and the function
* in production, the East US 2 gateway reaches the East US 2 Function App (call the regional gateway directly)

## Adding an API or a consumer

* **New operation:** add it to `operations` of the API in each variable file.
* **New API:** add an entry to `function_apis` and list it under a product in `api_products`.
* **New consumer:** add a line to the product's `subscriptions`. It gets its own key and Key Vault secret.

Not verified: none of this has been applied to a live subscription. The policy syntax and the
resource arguments are checked against the provider and with mocked plans only.
