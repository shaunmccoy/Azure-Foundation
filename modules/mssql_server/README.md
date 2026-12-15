# Azure SQL server

Creates an Azure SQL logical server with a Microsoft Entra ID administrator, databases, an
optional private endpoint, Defender for SQL and auditing to Log Analytics.

## Example

```hcl
module "sql" {
  source = "../../modules/mssql_server"

  name                       = "example-sql"
  resource_group_name        = "example-rg"
  location                   = "centralus"
  log_analytics_workspace_id = var.log_analytics_workspace_id

  entra_administrator = {
    login_username = "sql-admins"
    object_id      = "00000000-0000-0000-0000-000000000001"
  }

  private_endpoint = {
    subnet_id            = var.private_endpoint_subnet_id
    private_dns_zone_ids = [var.sql_private_dns_zone_id]
  }

  databases = { app = { sku_name = "GP_S_Gen5_2" } }
}
```

## Changed from the legacy modules

* Replaces `sqlserver_database`, `sql_database` and `sqlserver_aad_admin`; the retired `azurerm_sql_*` resources became `azurerm_mssql_*`.
* Entra ID-only authentication is the default and there is no password input. For a server that still needs a SQL login, set `entra_authentication_only = false` and `sql_administrator`; the password is generated and stored in the Key Vault you name (it is also in Terraform state).
* Public network access is off. The default `0.0.0.0` "allow Azure services" firewall rule is gone; use `private_endpoint`, or explicit `firewall_rules` / `virtual_network_subnet_ids`.
* Auditing goes to Log Analytics instead of a storage account, so no storage access key is passed in.
* Databases are a map with `sku_name` (replaces edition + service objective) and are zone redundant where the SKU allows. The `default_secondary_location` output no longer exists in the provider.
* TLS 1.2 minimum, a system-assigned identity and Defender for SQL are on by default.
