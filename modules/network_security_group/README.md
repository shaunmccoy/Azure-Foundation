# Network security group

Creates a network security group with an optional baseline (SSH, RDP and ICMP from the virtual
network, Azure load balancer probes, then deny all other inbound), any custom rules, and diagnostics to Log Analytics.

## Example

```hcl
module "network_security_group" {
  source = "../../modules/network_security_group"

  name                       = "example-nsg"
  resource_group_name        = "example-rg"
  location                   = "centralus"
  log_analytics_workspace_id = module.log_analytics.id

  rules = {
    Inbound-HTTPS = {
      priority                = 120
      direction               = "Inbound"
      access                  = "Allow"
      protocol                = "Tcp"
      destination_port_ranges = ["443"]
      source_address_prefixes = ["10.0.0.0/8"]
    }
  }
}
```

## Changed from the legacy module

* Replaces the legacy `nsg` module. Its `nsg_rules` list, where every rule had to spell out all
  sixteen attributes, is the `rules` map keyed by rule name with defaults; ports and addresses
  are always lists. Each rule is its own resource (the legacy inline `security_rule` list
  rewrote the whole group on any change).
* The `example/NSG_ASE` rule set is not built in. It opened the management ports of App Service
  Environment v1/v2, which Azure retired in August 2024; v3 needs no such rules. Pass
  service-specific rules through `rules`.
* `location` is an input, diagnostics always go to Log Analytics, and the outputs are `id` and
  `name` instead of the whole resource.
