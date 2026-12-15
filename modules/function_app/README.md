# function_app

Creates a Linux or Windows function app on an existing dedicated or Elastic Premium plan. The
Functions host reaches its storage account with the app's managed identity, not an account key.

```hcl
module "function_app" {
  source = "../../modules/function_app"

  name                       = "example-func"
  resource_group_name        = azurerm_resource_group.app.name
  location                   = "centralus"
  service_plan_id            = module.service_plan.id
  os_type                    = "Linux"
  storage_account_id         = module.storage.id
  application_stack          = { python_version = "3.12" }
  virtual_network_subnet_id  = var.app_integration_subnet_id
  log_analytics_workspace_id = var.log_analytics_workspace_id

  application_insights_connection_string = module.application_insights.connection_string
}
```

Consumption (Y1) plans are not supported: on Windows they need a key-based Azure Files share.
Use Flex Consumption (`azurerm_function_app_flex_consumption`, not covered here) for
serverless. On Elastic Premium set `always_on = false` and deploy as a package.

## Changed from the legacy module

- `azurerm_function_app` no longer exists; `os_type` selects `azurerm_linux_function_app` or
  `azurerm_windows_function_app`. `funcapp_name` and `ase_paln_id` are now `name` and `service_plan_id`.
- `storage_account_name` and the storage access key input are replaced by `storage_account_id`;
  the module grants the app's identity the data roles on the account.
- Runtime `~3` is out of support; the runtime is fixed at `~4`, the only supported version. Set
  the language with `application_stack`.
- HTTPS only, TLS 1.2 minimum, FTPS and basic-auth publishing disabled, public access off by
  default, optional private endpoint and VNet integration.
- Diagnostics are always on; `log_analytics_workspace_id` is required.
