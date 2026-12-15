# Recovery Services vault

Creates a Recovery Services vault for Azure Backup and Site Recovery with geo-redundant storage,
cross-region restore, immutability, a system-assigned identity and diagnostics to Log Analytics.

## Example

```hcl
module "recovery_vault" {
  source = "../../modules/recovery_vault"

  name                       = "example-vault"
  resource_group_name        = "example-rg"
  location                   = "centralus"
  log_analytics_workspace_id = module.log_analytics.id
  tags                       = local.common_tags
}
```

## Changed from the legacy module

* Replaces the legacy `recovery_vault` module; no code change was needed to cover it.
* `soft_delete_enabled` is not an input: azurerm 5.14 has no such argument, so the vault keeps
  the platform default (soft delete on). `vault_sku` is fixed at `Standard`.
* Diagnostics use the `allLogs` category group and resource-specific tables instead of a list of
  fourteen category names, and the per-category retention setting, which Azure retired, is gone.
  Retention is set on the workspace.
* `log_analytics_workspace_id` is required; the legacy module skipped diagnostics when it was
  empty.
* New: storage redundancy, cross-region restore, immutability and a managed identity.
* Outputs `id` and `name` (was `vault_resource_id`).
