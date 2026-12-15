# Offline tests: no Azure credentials needed. Run with `terraform test`.
mock_provider "azurerm" {}

variables {
  name                   = "example-udr"
  resource_group_name    = "rg"
  location               = "centralus"
  internet_route_cidrs   = ["192.0.2.0/24"]
  black_hole_route_cidrs = ["10.0.64.0/18"]
}

run "defaults" {
  command = plan

  assert {
    condition     = azurerm_route_table.this.bgp_route_propagation_enabled
    error_message = "Gateway routes should propagate by default."
  }

  assert {
    condition     = azurerm_route.default[0].address_prefix == "0.0.0.0/0" && azurerm_route.default[0].next_hop_type == "VirtualNetworkGateway"
    error_message = "The default route should send 0.0.0.0/0 to the virtual network gateway."
  }

  assert {
    condition     = azurerm_route.internet["192.0.2.0/24"].name == "INTERNET-192-0-2-0-24" && azurerm_route.internet["192.0.2.0/24"].next_hop_type == "Internet"
    error_message = "Internet routes should be keyed and named by CIDR."
  }

  assert {
    condition     = azurerm_route.black_hole["10.0.64.0/18"].next_hop_type == "None"
    error_message = "Black-hole routes should drop traffic."
  }

  assert {
    condition     = length(azurerm_route.custom) == 0
    error_message = "No custom routes unless asked for."
  }
}

run "default_route_through_a_firewall" {
  command = plan

  variables {
    default_next_hop_type       = "VirtualAppliance"
    default_next_hop_ip_address = "10.0.0.4"
  }

  assert {
    condition     = azurerm_route.default[0].next_hop_in_ip_address == "10.0.0.4"
    error_message = "The default route should point at the appliance IP."
  }
}

run "custom_routes_without_a_default_route" {
  command = plan

  variables {
    default_route_enabled = false
    routes = {
      To-Shared-Services = {
        address_prefix         = "10.0.8.0/22"
        next_hop_type          = "VirtualAppliance"
        next_hop_in_ip_address = "10.0.0.4"
      }
      AzureMonitor-Direct = {
        address_prefix = "AzureMonitor"
        next_hop_type  = "Internet"
      }
    }
  }

  assert {
    condition     = length(azurerm_route.default) == 0
    error_message = "default_route_enabled = false should leave 0.0.0.0/0 alone."
  }

  assert {
    condition     = azurerm_route.custom["To-Shared-Services"].next_hop_in_ip_address == "10.0.0.4" && azurerm_route.custom["AzureMonitor-Direct"].address_prefix == "AzureMonitor"
    error_message = "Each routes entry should become one route named by its key."
  }

  assert {
    condition     = output.route_address_prefixes == ["192.0.2.0/24", "10.0.64.0/18", "AzureMonitor", "10.0.8.0/22"]
    error_message = "route_address_prefixes should list Internet, black-hole and custom prefixes."
  }
}

run "rejects_appliance_default_without_ip" {
  command = plan

  variables {
    default_next_hop_type = "VirtualAppliance"
  }

  expect_failures = [var.default_next_hop_ip_address]
}

run "rejects_unknown_default_next_hop_type" {
  command = plan

  variables {
    default_next_hop_type = "Firewall"
  }

  expect_failures = [var.default_next_hop_type]
}

run "rejects_custom_appliance_route_without_ip" {
  command = plan

  variables {
    routes = {
      To-Shared-Services = {
        address_prefix = "10.0.8.0/22"
        next_hop_type  = "VirtualAppliance"
      }
    }
  }

  expect_failures = [var.routes]
}

run "rejects_reserved_route_name" {
  command = plan

  variables {
    routes = {
      DefaultRoute = {
        address_prefix = "0.0.0.0/0"
        next_hop_type  = "Internet"
      }
    }
  }

  expect_failures = [var.routes]
}
