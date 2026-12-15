# web_app

Creates a Linux or Windows web app on an existing App Service plan: HTTPS only, TLS 1.2+, no
FTP or basic-auth publishing, a managed identity, private by default, diagnostics to Log Analytics.

```hcl
module "web_app" {
  source = "../../modules/web_app"

  name                       = "example-web-app"
  resource_group_name        = azurerm_resource_group.app.name
  location                   = "centralus"
  service_plan_id            = module.service_plan.id
  os_type                    = "Linux"
  application_stack          = { dotnet_version = "8.0" }
  virtual_network_subnet_id  = var.app_integration_subnet_id
  log_analytics_workspace_id = var.log_analytics_workspace_id

  private_endpoint = {
    subnet_id            = var.private_link_subnet_id
    private_dns_zone_ids = [var.azurewebsites_dns_zone_id]
  }
}
```

For a public app set `public_network_access_enabled = true` and narrow it with
`ip_restrictions`. In an internal App Service Environment neither that nor `private_endpoint`
is needed.

## Changed from the legacy module

- Replaces `app_service`. `azurerm_app_service` no longer exists; `os_type` selects
  `azurerm_linux_web_app` or `azurerm_windows_web_app`.
- `appsvc_name` is now `name` and `ase_paln_id` is now `service_plan_id` (any plan, not only
  one in an App Service Environment).
- HTTPS only, TLS 1.2 minimum, HTTP/2, FTPS and basic-auth publishing disabled.
- Public network access is off by default; private endpoint, VNet integration and access
  restrictions are available as inputs.
- `application_stack` sets the runtime; container images are pulled with a managed identity.
- Diagnostics are always on; `log_analytics_workspace_id` is required.
