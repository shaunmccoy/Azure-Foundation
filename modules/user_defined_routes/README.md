# User-defined routes

Creates a route table with a default route, routes straight to the Internet and black-hole
routes by CIDR, and any additional named routes. Associate it with subnets in the calling
configuration.

## Example

```hcl
module "user_defined_routes" {
  source = "../../modules/user_defined_routes"

  name                        = "example-udr"
  resource_group_name         = "example-rg"
  location                    = "centralus"
  default_next_hop_type       = "VirtualAppliance"
  default_next_hop_ip_address = "10.0.0.4"
  black_hole_route_cidrs      = ["10.0.64.0/18"]

  routes = {
    To-Shared-Services = {
      address_prefix         = "10.0.8.0/22"
      next_hop_type          = "VirtualAppliance"
      next_hop_in_ip_address = azurerm_firewall.hub.ip_configuration[0].private_ip_address
    }
  }
}
```

## Changed from the legacy module

* Replaces the legacy `route-table` module. `location` is an input (the legacy module read it
  from the resource group), and each route is its own resource, so changing one does not
  rewrite the table.
* The legacy `route_table.route_entries` list is the `routes` map, keyed by route name. Its
  separate `next_hop_in_dynamic_private_ip` override is not needed: a route's
  `next_hop_in_ip_address` can be another resource's attribute.
* `default_route_enabled = false` gives a table without a 0.0.0.0/0 route, as the legacy module
  could. Gateway route propagation is the `bgp_route_propagation_enabled` input (was fixed on).
* Outputs `id`, `name` and `route_address_prefixes` instead of the whole resource.
