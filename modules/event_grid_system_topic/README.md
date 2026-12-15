# event_grid_system_topic

Creates an Event Grid system topic for one Azure resource, with a managed identity for delivery
and diagnostics sent to Log Analytics.

```hcl
module "storage_events" {
  source = "../../modules/event_grid_system_topic"

  name                       = "EXAMPLE-STORAGE-EVENTS"
  resource_group_name        = azurerm_resource_group.app.name
  location                   = "centralus"
  source_resource_id         = module.storage.id
  topic_type                 = "Microsoft.Storage.StorageAccounts"
  log_analytics_workspace_id = var.log_analytics_workspace_id
}
```

Add subscriptions with `azurerm_eventgrid_system_topic_event_subscription`, using the `name`
output, and grant `principal_id` a sender role on each destination so delivery uses the identity.

## Changed from the legacy module

- Replaces `event_grid_system`. The ARM template deployment and its JSON template are gone; the
  topic is the native `azurerm_eventgrid_system_topic` resource, so Terraform sees drift and
  deletes the topic on destroy.
- `deployment_name` and `subscription_id` are no longer needed.
- `event_grid_name`, `event_source_resource_id` and `event_source_topic_type` are now `name`,
  `source_resource_id` and `topic_type`; the output `event_grid_resource_id` is now `id`.
- The topic has a system-assigned identity.
- Diagnostics are always on (`log_analytics_workspace_id` is required); the per-category
  retention settings were removed from Azure, so retention is set on the workspace.
