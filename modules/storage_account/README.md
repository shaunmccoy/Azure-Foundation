# storage_account

Creates a general-purpose v2 or Data Lake Gen2 storage account with secure defaults, optional
containers, static website hosting and private endpoints.

```hcl
module "storage" {
  source = "../../modules/storage_account"

  name                       = "orgpexample01"
  resource_group_name        = azurerm_resource_group.storage.name
  location                   = "centralus"
  log_analytics_workspace_id = var.log_analytics_workspace_id

  containers = ["data"]
  private_endpoints = {
    blob = { subnet_id = var.private_link_subnet_id, private_dns_zone_ids = [var.blob_dns_zone_id] }
  }
}
```

Set `hierarchical_namespace_enabled = true` and add a `dfs` private endpoint for a data lake.

## Changed from the legacy modules

- One module replaces `storage_account`, `storage_account_https_traffic`,
  `storage_account_privatelink`, `Storage_private_link` and `data_lake_storage`.
- No shared keys, no public blobs, TLS 1.2, public network access off unless subnets are listed.
- Private endpoints register in private DNS through zone groups; no hand-written A records and
  no `az` commands run from Terraform.
- Callers pass subnet IDs instead of virtual network and subnet names.
- Zone-redundant by default, with blob and container soft delete.
