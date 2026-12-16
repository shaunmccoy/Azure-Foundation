# API integration: API Management and Function Apps

How consumers such as MuleSoft reach Azure Function App endpoints through the API Management
gateway over private connectivity, how that is configured per environment, and what is still
undecided. Names, host names and IDs in this repository are placeholders.

## Scope

In scope:

* the API Management service, the APIs it publishes and who may call them (`configs/apim`)
* private connectivity from the gateway to the Function Apps: private endpoints, private DNS
  and subnet network rules (`configs/spoke`)
* deploying and validating both across environments (`pipelines/`, `scripts/`)

Kept separate, and not changed by this work:

* the public entry point in front of the gateway (`configs/hub-appgateway`, `configs/global-ingress`)
* alerting, monitoring and dashboards. The API layer only makes failure details available
  (see "Failure details"); what is built on top of them belongs to the monitoring work.
* the Function App and its code, which the application team owns

```
consumer (MuleSoft, others)
        |  HTTPS
        v
API Management gateway, private addresses only            configs/apim
  API "document-index", product "document-index-consumers"
        |  HTTPS over the virtual network
        v
private endpoint in the PrivateLink subnet                 configs/spoke
        |
        v
Function App: DocumentIndexScanStatus, DocumentIndexUploadStatus
```

## APIs in scope

| API | Operation | Gateway route | Function route |
| --- | --- | --- | --- |
| Document Index | `DocumentIndexScanStatus` | `/document-index/DocumentIndexScanStatus` | `/api/DocumentIndexScanStatus` |
| Document Index | `DocumentIndexUploadStatus` | `/document-index/DocumentIndexUploadStatus` | `/api/DocumentIndexUploadStatus` |

The API path and the HTTP method of each operation are TBD (see the summary at the end).

## Where each setting lives

Nothing environment-specific is written into module or config code. Every value is an input,
set in one environment file per environment.

| Setting | Input | File |
| --- | --- | --- |
| Gateway host name | `gateway_custom_domains[].host_name` | `configs/apim/environments/<ENV>.tfvars` |
| API path, operations, methods | `function_apis.<api>.path`, `.operations` | same |
| Function App URL | `function_apis.<api>.backend.url` | same |
| Function App resource ID | `function_apis.<api>.backend.function_app_id` | same |
| Function App per extra region | `function_apis.<api>.regional_backends` | same (production) |
| Gateway-to-Function-App authentication | `function_apis.<api>.backend_auth` | same |
| Consumers | `api_products.<product>.subscriptions` | same |
| Function App private endpoint | `private_endpoints.<name>` | `configs/spoke/environments/API/<ENV>.tfvars` |
| Subnet network rules | `subnet_nsg_rules.<subnet>` | same |
| Central private DNS zones | `private_dns_zones` | `configs/hub-base/environments/CUS-PROD.tfvars` |

Environment files: `CUS-DEV`, `CUS-UAT`, `CUS-PROD` (which also names the East US 2 Function
App), and for the spoke additionally `EU2-PROD`.

## Deployment

`pipelines/azure-pipelines-api-release.yml` deploys `configs/apim` to development, UAT and
production in turn. It is the YAML form of a classic release pipeline: one stage per
environment, with the templates in `pipelines/templates/` in the role of task groups.

Each stage runs:

1. **Pre-flight.** `scripts/check-private-backends.sh` (every Function App behind a route has a private endpoint declared) and `scripts/check-tbd.sh` (lists undecided settings; in UAT and production it stops the release while any remain).
2. **Plan**, published as an artifact.
3. **Apply** of exactly that plan, after approval on the Azure DevOps environment `foundation-<ENV>`.
4. **Validate.** `scripts/validate-api-routes.sh` on an agent inside the network.

Pipeline variables, in the variable group `terraform-<ENV>`:

| Variable | Required | Purpose |
| --- | --- | --- |
| `agent_pool` | yes | Self-hosted agent pool with network access to the gateway and the state storage |
| `tenant_id` | yes | Entra tenant the agent's managed identity signs in to |
| `tf_state_subscription_id` | yes | Subscription of the Terraform state storage account |
| `tf_state_resource_group` | yes | Resource group of the state storage account |
| `tf_state_storage_account` | yes | State storage account name |
| `apim_validation_subscription_key` | no, secret | Subscription key used only by the route check. Without it the authenticated call is skipped and reported as skipped |

Gateway host names, Function App names and URLs are deliberately not pipeline variables.

## Private connectivity and network rules

Both use the patterns the spoke already had for its own Key Vault and storage endpoints.

| Item | How it is represented | Where |
| --- | --- | --- |
| Gateway inbound | Internal virtual network mode: private addresses only. A test fails if an environment file changes this | `configs/apim` |
| Function App private endpoint | `private_endpoints` entry: created in the `PrivateLink` subnet and `PRIVATELINK` resource group, registered in the central `privatelink.azurewebsites.net` zone through a DNS zone group | `configs/spoke/private_endpoints.tf` |
| Gateway subnet rules | Network security group with the rules API Management requires, attached before the service is created | `modules/api_management/network.tf` |
| Gateway-to-endpoint flow | `subnet_nsg_rules` entry on the `PrivateLink` subnet allowing 443 from the `APIManagement` subnet | `configs/spoke/network_rules.tf` |
| Gateway subnet routing | Route table with a default route to the Internet for the Azure control plane; traffic to the endpoint stays in the virtual network | `additional_route_tables` in the spoke file |

### Prerequisites

* `configs/hub-base` deployed for the region, including the central private DNS zones on the hub that hosts them (`privatelink.azurewebsites.net` is in the list).
* `configs/spoke` deployed for the API business unit in each region, with the `APIManagement` and `PrivateLink` subnets.
* The Function App exists, with public network access off. Its resource ID is needed for the private endpoint and its host name for the route.
* The identity that runs Terraform can create a private endpoint against the Function App (approve rights on the app, or the same subscription) and can write to the central private DNS zone.
* A self-hosted agent inside the network for the route validation.

### DNS and network dependencies

* The virtual network's DNS servers must forward `privatelink.azurewebsites.net` (and the other privatelink zones) to Azure DNS at 168.63.129.16. Without this the gateway resolves the Function App to its public address and calls fail.
* The central zone must be linked to the virtual networks whose DNS servers do the forwarding (`private_dns_linked_vnet_ids` in the hub file).
* The private endpoint registers two records, `<app>` and `<app>.scm`, in the zone.
* The gateway and the endpoint are in the same virtual network per region, so no peering or firewall hop is involved. If they are ever split across networks, peering and any firewall rules become prerequisites.
* A multi-region gateway needs a Function App and a private endpoint in each region.

### Deployment assumptions

* Order: hub, then spoke (endpoint and rules), then `configs/apim` (routes). The pre-flight check enforces that an endpoint is declared, not that it is deployed.
* One Function App serves both operations in an environment.
* Function routes use the default `/api` prefix and the function's name.
* Creating the API Management service itself, or adding a region to it, takes hours; later API-only changes take minutes.
* Environment files with TBD markers can be deployed to development only.

## Authentication: decisions required

The repository does not choose an authentication design. Two decisions are needed before UAT.

**1. Consumer to gateway.** API Management requires a subscription key on these APIs, which is
its built-in default and identifies the calling system. Whether callers must also present a
token, from which issuer, and how keys are handed to each consumer are not decided. No token
validation policy and no key store are configured.

**2. Gateway to Function App.** The environment files set `backend_auth = { type = "none" }`,
so the gateway adds no credential. The module can instead use the gateway's managed identity
(needs the Function App's application ID URI) or send a function key from a named value
(needs an approved secret store). Neither is configured, and no issuer, flow or storage
method is assumed.

Until decision 2 is made, a Function App that demands a key or token will answer 401 and the
route validation will report it.

## Failure details

Captured by the API layer, in the Application Insights component of the API Management service:

| Failure | What is recorded |
| --- | --- |
| Gateway error (policy, timeout, backend unreachable) | Trace with error source, reason, message, policy scope, section and policy ID, operation, gateway region and correlation ID |
| Function App returns 5xx | Trace with status code, operation, gateway region, correlation ID and the first 2,048 characters of the response, which is where the Function App reports exception details such as an OnBase queue error |
| Every request | Request diagnostics with W3C correlation; errors are always recorded |

Protection against leaking credentials:

* Before a trace is written, values of `Authorization`, bearer tokens, JWT-shaped strings, connection strings, `code`/`sig`/`subscription-key` query values and any key ending in password, secret, token or key are replaced with `***`.
* Request diagnostics mask the `Authorization`, `Ocp-Apim-Subscription-Key`, `x-functions-key` and cookie headers and hide the `code`, `subscription-key`, `sig` and `access_token` query parameters. Request and response bodies are not logged by diagnostics.
* The failure policy never reads request headers or subscription keys.

What the gateway cannot see: exception properties the Function App logs itself (exception
type, stack, custom properties such as the OnBase queue name and error code). Those are
written by the application to its own Application Insights, linked to the gateway's records
by the correlation ID. Which properties the application logs, and their names, are TBD with
the application team; the same no-credentials rule applies there.

## Validation

| When | What | How |
| --- | --- | --- |
| Every change, offline | Formatting, `terraform validate`, plans of every environment file against a mocked provider | `scripts/validate.sh` |
| | Routes map to the gateway path and the same-named function; each file points at its own environment's Function App; each gateway region has a Function App; the gateway stays private | `configs/apim/tests/apim.tftest.hcl` |
| | The API spoke declares the Function App endpoint and the gateway-to-endpoint rule with its own subnet ranges | `configs/spoke/tests/spoke.tftest.hcl` |
| | Routing, authentication options, failure capture and masking in the generated policy | `modules/api_management_function_api/tests/plan.tftest.hcl` |
| | Every Function App behind a route has a private endpoint declared | `scripts/check-private-backends.sh` |
| Before deploy | No undecided settings (UAT, production) | `scripts/check-tbd.sh --fail <files>` |
| After deploy | Gateway status, 401 without a key on every route, Function App resolves to a private address, authenticated call per GET route | `scripts/validate-api-routes.sh` |

To see what the post-deploy check will do without calling anything:

```bash
scripts/validate-api-routes.sh --dry-run outputs.json
```

where `outputs.json` comes from `terraform output -json` in `configs/apim`.

## Who provides what

| Team | Provides |
| --- | --- |
| API platform | API names, paths and operations; products and subscriptions; gateway policy; release pipeline |
| Application | Function App, function names and methods, resource ID and host name per environment; its side of the authentication decision; its own exception logging |
| Infrastructure / network | Spoke subnets, private endpoint, private DNS zone and forwarding, subnet rules, agent pool |
| Consumers (MuleSoft, others) | Calling the gateway host name; their side of the authentication decision |

## TBD summary for review

Every item below is marked `TBD` in the environment files; `scripts/check-tbd.sh` lists them.

| Item | Current placeholder | Needed from |
| --- | --- | --- |
| Gateway host name per environment | `api.dev.example.com`, `api.uat.example.com`, `api.example.com` | API platform, DNS owners |
| API path | `document-index` | API platform, application |
| HTTP method of each operation | `GET` for both | Application |
| Function App host name and resource ID per environment and region | `org-<region>-api-<env>-docindex-func` | Application |
| Gateway-to-Function-App authentication | none configured | Application, security |
| Consumer authentication beyond the subscription key, and how keys are distributed | none configured | Security, consumers |
| Other systems that reach the private endpoints in the `PrivateLink` subnet | only the gateway flow is listed; no deny rule | Infrastructure / network |
| Exception and OnBase error properties the Function App logs | not defined here | Application |
| Subscriptions, tenant, address ranges | placeholders throughout the environment files (not individually marked) | Infrastructure |

## Not verified

Nothing here has been applied to a live subscription. Policy syntax, resource arguments and
pipeline YAML are checked against the provider, with mocked plans, with a rendered copy of the
policy run against sample payloads, and with a local stand-in for the gateway. Azure DevOps
has not parsed the pipelines.
