# Container registry

Creates an Azure Container Registry that is private by default: Premium, zone redundant, no
admin account, no public endpoint, a private endpoint, role assignments and diagnostics to Log
Analytics.

## Example

```hcl
module "container_registry" {
  source = "../../modules/container_registry"

  name                       = "exampleacr"
  resource_group_name        = "example-rg"
  location                   = "centralus"
  log_analytics_workspace_id = module.log_analytics.id
  tags                       = local.common_tags

  private_endpoint = {
    subnet_id            = module.vnet.subnet_ids["PrivateLink"]
    private_dns_zone_ids = [local.central_dns_zone_ids["privatelink.azurecr.io"]]
  }

  role_assignments = {
    aks = { principal_id = "00000000-0000-0000-0000-000000000011", role_definition_name = "AcrPull" }
  }
}
```

## Changed from the legacy module

* Merges `azure_container_registry` and `azure_container_registry_output_ID` (same resource).
* The admin account is always off and its user name and password are no longer outputs (one
  legacy variant also output the whole resource, password included). Grant `AcrPull` / `AcrPush`
  to Entra ID identities with `role_assignments`.
* Public network access is off by default and `private_endpoint` is new. Basic and Standard
  must set `public_network_access_enabled = true` explicitly.
* `georeplication_locations` (a list) became `georeplications` (a map by region, zone
  redundant by default), because the provider replaced the argument with a block.
* New: zone redundancy, dedicated data endpoints, diagnostic settings, a `login_server` output.
