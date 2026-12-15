# Private endpoint

Creates one private endpoint for an existing resource, and registers it in the private DNS
zone(s) you pass. Use it for services whose own module has no `private_endpoint` input; the
storage, Key Vault and container registry modules already create theirs.

## Example

```hcl
module "sql_private_endpoint" {
  source = "../../modules/private_endpoint"

  name                           = "PRIVATELINK-SQL-EXAMPLE"
  resource_group_name            = "example-rg"
  location                       = "centralus"
  subnet_id                      = module.vnet.subnet_ids["PrivateLink"]
  private_connection_resource_id = azurerm_mssql_server.example.id
  subresource_names              = ["sqlServer"]
  private_dns_zone_ids           = [local.central_dns_zone_ids["privatelink.database.windows.net"]]
  tags                           = local.common_tags
}
```

## Changed from the legacy module

* Takes `subnet_id` instead of looking the subnet up from a virtual network name, subnet name
  and resource group; the unused virtual network data source is gone.
* New `private_dns_zone_ids`: the endpoint keeps its own A record in the central
  `privatelink.*` zone. The legacy module left DNS to be done by hand.
* New `is_manual_connection` / `request_message` for targets owned by someone else, and
  `static_ip_addresses` for a fixed IP.
* The `enable_private_endpoint` switch is gone; put `count` or `for_each` on the module call.
* `subresource_name` is now `subresource_names` and accepts one entry, which is what Azure allows.
* Outputs `id`, `name`, `private_ip_address`, `network_interface_id` and `custom_dns_configs`
  (the legacy outputs were all commented out).
