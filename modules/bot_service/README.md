# bot_service

Creates an Azure Bot resource that registers a bot application (hosted elsewhere, for example
with `modules/web_app`) with Azure AI Bot Service, authenticating with a managed identity.

```hcl
module "bot" {
  source = "../../modules/bot_service"

  name                       = "EXAMPLE-BOT"
  resource_group_name        = azurerm_resource_group.bot.name
  endpoint                   = "https://example-bot.example.com/api/messages"
  microsoft_app_id           = var.bot_identity_client_id
  microsoft_app_msi_id       = var.bot_identity_id
  microsoft_app_tenant_id    = var.tenant_id
  log_analytics_workspace_id = var.log_analytics_workspace_id

  public_network_access_enabled = true # needed for Microsoft Teams and most other channels
}
```

Attach the same user-assigned identity to the app that hosts the bot. Channels are added with
the `azurerm_bot_channel_*` resources, using the `name` output.

## Changed from the legacy module

- Replaces `web_app_bot`. Microsoft deprecated the "Web App Bot" and "Bot Channels Registration"
  resource kinds in favour of the Azure Bot resource (`azurerm_bot_service_azure_bot`).
- `bot_application_id` is now `microsoft_app_id`. The identity type and tenant are required:
  multi-tenant bots can no longer be created, and the default is a user-assigned identity.
- `global_app_ind` is gone; `location` defaults to `global`.
- Public network access and local (secret-based) authentication are off unless enabled;
  private endpoints are available for the `Bot` and `Token` sub-resources.
- Diagnostics are always on and use the `allLogs` category group; `diagnostics_name`,
  `diagnostic_log_category_list` and `log_analytics_retention_days` are gone.
