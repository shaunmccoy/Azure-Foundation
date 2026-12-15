# application_insights

Creates a workspace-based Application Insights component that accepts telemetry only from
Entra ID-authenticated senders and, by default, only through an Azure Monitor private link scope.

```hcl
module "application_insights" {
  source = "../../modules/application_insights"

  name                       = "EXAMPLE-APPINSIGHTS"
  resource_group_name        = azurerm_resource_group.app.name
  location                   = "centralus"
  log_analytics_workspace_id = var.log_analytics_workspace_id

  private_link_scope = { name = "EXAMPLE-AMPLS", resource_group_name = "example-monitor-rg" }

  role_assignments = {
    app = { principal_id = module.web_app.principal_id, role_definition_name = "Monitoring Metrics Publisher" }
  }
}
```

Without a private link scope, set `internet_ingestion_enabled` and `internet_query_enabled` to
`true`. Senders must authenticate with Entra ID: set the app setting
`APPLICATIONINSIGHTS_AUTHENTICATION_STRING = "Authorization=AAD"` next to the connection string.

## Changed from the legacy module

- Classic components were retired; the component is workspace-based and
  `log_analytics_workspace_id` is required.
- `appinsights_name` is now `name`; `application_type` defaults to `web`.
- Instrumentation-key-only ingestion is off (`local_authentication_enabled = false`), so the
  `instrumentation_key` output is gone. `connection_string` remains, marked sensitive.
- Public ingestion and query are off unless enabled; the component can join a private link scope.
- Retention, sampling, daily cap, IP masking and role assignments are new inputs.
