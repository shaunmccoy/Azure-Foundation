# Splunk Observability Cloud (SignalFx) Azure integration

Creates the Azure integration in Splunk Observability Cloud and, optionally, grants its service
principal `Monitoring Reader` on each monitored subscription.

## Example

```hcl
provider "signalfx" {
  auth_token = var.signalfx_auth_token # sensitive; from the pipeline's secret store
  api_url    = "https://api.us1.signalfx.com"
}

module "signalfx_integration" {
  source = "../../modules/signalfx_integration"

  name          = "Azure - example"
  tenant_id     = "00000000-0000-0000-0000-000000000001"
  client_id     = module.splunk_identity.client_id
  client_secret = data.azurerm_key_vault_secret.splunk.value
  subscriptions = ["00000000-0000-0000-0000-000000000003"]
  services      = ["microsoft.compute/virtualmachines", "microsoft.storage/storageaccounts"]

  monitoring_role_assignment = { principal_object_id = module.splunk_identity.object_id }
}
```

## Changed from the legacy module

* No `provider` blocks. The legacy module configured `signalfx` and `azurerm` itself, with a
  service principal client ID, secret and tenant ID written into the code; the caller's
  providers are used now, and `client_secret` is a required sensitive input with no default.
* `secret_key` / `app_id` / `object_id` are now `client_secret` / `client_id` /
  `monitoring_role_assignment.principal_object_id`. No input carries a default identity.
* `services` is required. The legacy default list of 54 types included retired ones.
* The role assignment is keyed by subscription ID and looks the role up by name; the legacy
  `count` could index past the subscription list.
* New: resource filters, custom namespaces, batch API, guest OS namespaces, named token.
* The legacy token-replacement pipeline YAML was not carried over.
