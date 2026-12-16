# Databricks workspace

Creates a VNet-injected Azure Databricks workspace with secure cluster connectivity (no public
IPs), optional private endpoints and storage firewall, and diagnostic logs to Log Analytics.

## Example

```hcl
module "databricks" {
  source = "../../modules/databricks_workspace"

  name                       = "example-dbw"
  resource_group_name        = "example-rg"
  location                   = "centralus"
  log_analytics_workspace_id = var.log_analytics_workspace_id

  virtual_network_id  = module.vnet.id
  public_subnet_name  = "databricks-host"
  private_subnet_name = "databricks-container"

  public_subnet_network_security_group_association_id  = azurerm_subnet_network_security_group_association.host.id
  private_subnet_network_security_group_association_id = azurerm_subnet_network_security_group_association.container.id

  private_endpoints = {
    backend = { subnet_id = var.private_endpoint_subnet_id, private_dns_zone_ids = [var.databricks_dns_zone_id] }
  }
}
```

## Changed from the legacy module

* Replaces `data_brick_workspace`. Both subnets must still be delegated to `Microsoft.Databricks/workspaces` and have a network security group; the two NSG association IDs are now required inputs so the workspace is created after them.
* Public network access is off by default, which needs the premium SKU and at least a `databricks_ui_api` private endpoint. Set `public_network_access_enabled = true` for the legacy behaviour.
* The per-region list of control-plane IP addresses for user-defined routes is not carried over: it goes stale. Use back-end private link (the default here) or the `AzureDatabricks` service tag in routes and firewall rules.
* `default_storage_firewall_enabled` replaces the manual "private endpoint for the DBFS storage account" step; the module creates the access connector it needs.
* Diagnostics are always on (premium), using the `allLogs` category group instead of a fixed category list.
