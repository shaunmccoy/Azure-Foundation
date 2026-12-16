# Internal load balancer

Creates a Standard internal load balancer with zone-redundant frontends, backend address
pools, health probes, load-balancing rules, inbound NAT rules and diagnostics to Log Analytics.

## Example

```hcl
module "load_balancer" {
  source = "../../modules/load_balancer"

  name                       = "example-lb"
  resource_group_name        = "example-rg"
  location                   = "centralus"
  log_analytics_workspace_id = var.log_analytics_workspace_id

  frontend_ip_configurations = { app = { subnet_id = module.vnet.subnet_ids["workload"], private_ip_address = "10.0.1.4" } }
  backend_address_pools      = ["app"]
  probes                     = { https = { port = 443, protocol = "Https", request_path = "/healthz" } }
  rules = {
    https = { frontend_ip_configuration_name = "app", backend_address_pool_name = "app", probe_name = "https", frontend_port = 443, backend_port = 443 }
  }
}
```

Attach machines with `azurerm_network_interface_backend_address_pool_association` and
`backend_address_pool_ids["app"]`, or pass the pool ID to `modules/linux_scaleset`.

## Changed from the legacy module (`load_balancer`)

* Frontends are zone-redundant (`zones = ["1", "2", "3"]`) unless told otherwise, and at least
  one is required. A dynamic address is `private_ip_address = null`, not an empty string.
* `nat_pool_config` is not ported: inbound NAT pools are the older (V1) mechanism, which Azure
  is retiring. A `nat_rules` entry with a port range and a backend pool (V2) replaces it.
* Rules reference pools and probes by name and are checked at plan time; they no longer fall
  back silently to "no pool" or "no probe". HA-ports rules, idle timeout, floating IP, session
  persistence and TCP reset (on by default) are available.
* Diagnostics are always on and use the `allLogs` category group; the per-category list and
  retention inputs are gone (retention is set on the workspace). Inputs and outputs are renamed.
* Backend VMs get no outbound internet access from this load balancer; use a NAT gateway.
