# Cosmos DB account

Creates an Azure Cosmos DB account with optional NoSQL databases and containers, Entra ID
data-plane role assignments, a private endpoint and diagnostics to Log Analytics.

## Example

```hcl
module "cosmosdb" {
  source = "../../modules/cosmosdb_account"

  name                       = "example-cosmos"
  resource_group_name        = "example-rg"
  location                   = "centralus"
  failover_locations         = [{ location = "eastus2" }]
  log_analytics_workspace_id = var.log_analytics_workspace_id

  private_endpoint = {
    subnet_id            = var.private_endpoint_subnet_id
    private_dns_zone_ids = [var.cosmos_private_dns_zone_id]
  }

  sql_databases = {
    orders = { containers = { items = { partition_key_paths = ["/customerId"], autoscale_max_throughput = 4000 } } }
  }

  sql_role_assignments = { app = { principal_id = var.app_principal_id } }
}
```

## Changed from the legacy modules

* Replaces `cosmos_database`, `cosmos_database_server` and `cosmos_sql_container`. TLS 1.2 minimum and diagnostics are always on.
* Account keys are disabled and no key or connection string is output; applications use Entra ID through `sql_role_assignments`. `local_authentication_enabled = true` brings keys back.
* Public network access is off unless `ip_range_filter` or `virtual_network_subnet_ids` is set. The unused VNet and subnet lookups are gone; pass `private_endpoint.subnet_id`.
* `location` is the write region and `failover_locations` the ordered read regions; replicas are zone redundant by default (set `zone_redundant = false` where the region has no zones).
* Defaults changed: Session consistency (was BoundedStaleness with bounds Azure rejects on multi-region accounts), single write region (was multi-write), continuous 7-day backup.
* Databases and containers are maps with per-item throughput; the fixed 400 RU/s and the hard-coded unique key are now inputs.
