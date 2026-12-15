# terraform_state

Creates the storage account and container that hold Terraform state for the `azurerm` backend.

```hcl
module "terraform_state" {
  source = "../../modules/terraform_state"

  name                       = "orgptfstate01"
  resource_group_name        = azurerm_resource_group.state.name
  location                   = "centralus"
  log_analytics_workspace_id = var.log_analytics_workspace_id

  private_endpoint = {
    subnet_id            = var.private_link_subnet_id
    private_dns_zone_ids = [var.blob_private_dns_zone_id]
  }

  contributor_principal_ids = {
    pipeline = var.pipeline_identity_principal_id
  }
}
```

Initialise a configuration against it with the `backend_config` output plus a `key`.

## Changed from the legacy module

- The caller supplies the resource group and the account name; nothing is randomly named.
- Access is by Entra ID role (`use_azuread_auth = true`), not storage account keys.
- Geo-zone-redundant storage, blob versioning, 90-day soft delete and a delete lock.
- No public access: private endpoint or listed subnets only.
