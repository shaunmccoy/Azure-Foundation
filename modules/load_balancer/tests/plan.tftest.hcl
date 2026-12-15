# Offline tests: no Azure credentials needed. Run with `terraform test`.
mock_provider "azurerm" {
  mock_resource "azurerm_lb" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Network/loadBalancers/example-lb"
    }
  }

  mock_resource "azurerm_lb_backend_address_pool" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Network/loadBalancers/example-lb/backendAddressPools/app"
    }
  }

  mock_resource "azurerm_lb_probe" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Network/loadBalancers/example-lb/probes/https"
    }
  }
}

variables {
  name                       = "example-lb"
  resource_group_name        = "rg"
  location                   = "centralus"
  log_analytics_workspace_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.OperationalInsights/workspaces/logs"

  frontend_ip_configurations = {
    app = {
      subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/vnet/subnets/workload"
    }
  }
}

run "frontend_only_defaults" {
  command = plan

  assert {
    condition     = azurerm_lb.this.sku == "Standard"
    error_message = "The load balancer must be Standard SKU."
  }

  assert {
    condition     = toset(azurerm_lb.this.frontend_ip_configuration[0].zones) == toset(["1", "2", "3"])
    error_message = "The frontend should be zone-redundant by default."
  }

  assert {
    condition     = azurerm_lb.this.frontend_ip_configuration[0].private_ip_address_allocation == "Dynamic" && azurerm_lb.this.frontend_ip_configuration[0].public_ip_address_id == null
    error_message = "The frontend should be internal, with a dynamic address unless one is given."
  }

  assert {
    condition     = length(azurerm_lb_backend_address_pool.this) == 0 && length(azurerm_lb_rule.this) == 0 && length(azurerm_lb_nat_rule.this) == 0
    error_message = "Nothing but the frontend is expected by default."
  }

  assert {
    condition     = one(azurerm_monitor_diagnostic_setting.this.enabled_log).category_group == "allLogs"
    error_message = "All log categories should go to Log Analytics."
  }
}

run "rules_probes_and_nat" {
  command = plan

  variables {
    frontend_ip_configurations = {
      app = {
        subnet_id          = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/vnet/subnets/workload"
        private_ip_address = "10.0.1.4"
      }
      regional = {
        subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/vnet/subnets/workload"
        zones     = []
      }
    }

    backend_address_pools = ["app", "nva"]

    probes = {
      https = { port = 443, protocol = "Https", request_path = "/healthz" }
      tcp   = { port = 22 }
    }

    rules = {
      https    = { frontend_ip_configuration_name = "app", backend_address_pool_name = "app", probe_name = "https", frontend_port = 443, backend_port = 8443 }
      dns      = { frontend_ip_configuration_name = "app", backend_address_pool_name = "app", probe_name = "tcp", protocol = "Udp", frontend_port = 53, backend_port = 53 }
      ha-ports = { frontend_ip_configuration_name = "regional", backend_address_pool_name = "nva", probe_name = "tcp", protocol = "All", frontend_port = 0, backend_port = 0 }
    }

    nat_rules = {
      ssh-one  = { frontend_ip_configuration_name = "app", frontend_port = 2201, backend_port = 22 }
      ssh-pool = { frontend_ip_configuration_name = "app", frontend_port_start = 50000, frontend_port_end = 50099, backend_address_pool_name = "app", backend_port = 22 }
    }
  }

  assert {
    condition     = { for frontend in azurerm_lb.this.frontend_ip_configuration : frontend.name => frontend.private_ip_address_allocation } == { app = "Static", regional = "Dynamic" }
    error_message = "A given private IP must be static."
  }

  assert {
    condition     = alltrue([for frontend in azurerm_lb.this.frontend_ip_configuration : frontend.zones == null if frontend.name == "regional"])
    error_message = "An empty zones list must produce a regional frontend."
  }

  assert {
    condition     = length(azurerm_lb_backend_address_pool.this) == 2 && length(azurerm_lb_probe.this) == 2 && length(azurerm_lb_rule.this) == 3
    error_message = "Every pool, probe and rule should be created."
  }

  assert {
    condition     = azurerm_lb_rule.this["https"].tcp_reset_enabled && !azurerm_lb_rule.this["dns"].tcp_reset_enabled
    error_message = "TCP reset should be on for TCP rules and off for UDP rules."
  }

  assert {
    condition     = azurerm_lb_probe.this["https"].request_path == "/healthz" && azurerm_lb_probe.this["tcp"].protocol == "Tcp"
    error_message = "Probe settings should be passed through, defaulting to Tcp."
  }

  assert {
    condition     = azurerm_lb_nat_rule.this["ssh-one"].frontend_port == 2201 && azurerm_lb_nat_rule.this["ssh-pool"].frontend_port_start == 50000
    error_message = "Both single-port and pool-based NAT rules should be created."
  }
}

run "rejects_missing_frontend" {
  command = plan

  variables {
    frontend_ip_configurations = {}
  }

  expect_failures = [var.frontend_ip_configurations]
}

run "rejects_http_probe_without_path" {
  command = plan

  variables {
    probes = { http = { port = 80, protocol = "Http" } }
  }

  expect_failures = [var.probes]
}

run "rejects_rule_with_unknown_references" {
  command = plan

  variables {
    backend_address_pools = ["app"]
    rules = {
      https = { frontend_ip_configuration_name = "missing", backend_address_pool_name = "app", frontend_port = 443, backend_port = 443 }
    }
  }

  expect_failures = [var.rules]
}

run "rejects_ha_ports_without_protocol_all" {
  command = plan

  variables {
    backend_address_pools = ["app"]
    rules = {
      ha = { frontend_ip_configuration_name = "app", backend_address_pool_name = "app", frontend_port = 0, backend_port = 0 }
    }
  }

  expect_failures = [var.rules]
}

run "rejects_nat_rule_mixing_port_and_range" {
  command = plan

  variables {
    backend_address_pools = ["app"]
    nat_rules = {
      ssh = { frontend_ip_configuration_name = "app", frontend_port = 2201, frontend_port_start = 50000, frontend_port_end = 50099, backend_address_pool_name = "app", backend_port = 22 }
    }
  }

  expect_failures = [var.nat_rules]
}
