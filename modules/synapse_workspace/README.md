# Synapse workspace

Creates an Azure Synapse Analytics workspace with its default Data Lake Gen2 filesystem, a
Microsoft Entra ID administrator, optional dedicated SQL pools, private endpoints, and
auditing and diagnostics to Log Analytics.

## Example

```hcl
module "synapse" {
  source = "../../modules/synapse_workspace"

  name                       = "examplesynapse"
  resource_group_name        = "example-rg"
  location                   = "centralus"
  storage_account_id         = module.data_lake.id
  log_analytics_workspace_id = var.log_analytics_workspace_id

  entra_administrator = {
    login     = "synapse-admins"
    object_id = "00000000-0000-0000-0000-000000000001"
    tenant_id = "00000000-0000-0000-0000-000000000002"
  }

  private_endpoints = { for k in ["Sql", "SqlOnDemand", "Dev"] : k => { subnet_id = var.private_endpoint_subnet_id } }
  sql_pools         = { warehouse = { sku_name = "DW100c" } }
}
```

## Changed from the legacy module

* Replaces `sql_synapse`, which could not plan (mismatched resource names, duplicate variables) and had the SQL administrator password written into the code.
* Entra ID-only authentication is the default and there is no password input. For SQL logins set `entra_authentication_only = false` and `sql_administrator`; the password is generated and stored in the Key Vault you name (it is also in Terraform state).
* The module no longer creates a storage account with a fixed name. Pass `storage_account_id`; the module creates the filesystem and grants the workspace identity Storage Blob Data Contributor on it.
* Public network access is off unless `firewall_rules` is set; the firewall rule with empty addresses is gone. Use `private_endpoints`.
* Managed virtual network and data exfiltration protection are on by default; both are fixed at creation.
* SQL pools and role assignments are maps; the default role-assignment principal is gone.
* Diagnostics use the `allLogs` category group; SQL auditing goes to Log Analytics.
