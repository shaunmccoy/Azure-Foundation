# service_plan

Creates an App Service plan for web apps and function apps, zone-balanced by default, with its
metrics sent to Log Analytics.

```hcl
module "service_plan" {
  source = "../../modules/service_plan"

  name                       = "EXAMPLE-PLAN"
  resource_group_name        = azurerm_resource_group.app.name
  location                   = "centralus"
  os_type                    = "Linux"
  sku_name                   = "P1v3"
  log_analytics_workspace_id = var.log_analytics_workspace_id
}
```

For a plan in an App Service Environment v3, set `app_service_environment_id` and an Isolated v2
`sku_name` such as `I1v2`.

## Changed from the legacy module

- Replaces `app_service_plan`. `azurerm_app_service_plan` no longer exists; this uses
  `azurerm_service_plan`.
- `kind` and `reserved` became `os_type`; `plan_tier` and `plan_size` became `sku_name`.
- `ase_plan_name` is now `name`; the output `asp_id` is now `id`.
- Capacity was fixed at 1; it is now `worker_count` (default 3) with zone balancing on. Set
  `zone_balancing_enabled = false` for SKUs below Premium v2.
- `app_service_environment_id` is optional, so the module also serves multi-tenant plans.
- Metrics go to Log Analytics; `log_analytics_workspace_id` is required.
