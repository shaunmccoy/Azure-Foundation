# app_service_environment

Creates an App Service Environment v3: internal (ILB) and zone-redundant by default, TLS 1.0/1.1
off, internal encryption on, platform logs sent to Log Analytics.

```hcl
module "app_service_environment" {
  source = "../../modules/app_service_environment"

  name                       = "EXAMPLE-ASE"
  resource_group_name        = azurerm_resource_group.app.name
  subnet_id                  = var.ase_subnet_id
  log_analytics_workspace_id = var.log_analytics_workspace_id
}
```

The subnet must be empty and delegated to `Microsoft.Web/hostingEnvironments`. For an ILB
environment, create a private DNS zone named after the `dns_suffix` output and point `*`, `@` and
`*.scm` at `internal_inbound_ip_addresses`. Create plans in it with `modules/service_plan`
(`app_service_environment_id`, Isolated v2 SKU).

## Changed from the legacy module

- Replaces `app_service_enviornment`. App Service Environment v1 and v2 were retired on
  31 August 2024; this deploys v3 (`azurerm_app_service_environment_v3`). v3 is a new
  environment, not an in-place upgrade: apps have to be migrated.
- `pricing_tier` and `front_end_scale_factor` are gone: v3 scales its front ends itself, and
  plans use Isolated v2 SKUs.
- The subnet is passed as `subnet_id`; virtual network and subnet names are no longer looked up.
- `ase_name` is now `name`; the output `ase_id` is now `id`.
- Zone redundancy, TLS and internal-encryption cluster settings and diagnostics are new.
