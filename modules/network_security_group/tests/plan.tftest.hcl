# Offline tests: no Azure credentials needed. Run with `terraform test`.
mock_provider "azurerm" {
  mock_resource "azurerm_network_security_group" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Network/networkSecurityGroups/example-nsg"
    }
  }
}

variables {
  name                       = "example-nsg"
  resource_group_name        = "rg"
  location                   = "centralus"
  log_analytics_workspace_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.OperationalInsights/workspaces/logs"
}

run "baseline_rules_by_default" {
  command = plan

  assert {
    condition     = length(azurerm_network_security_rule.default) == 5 && length(azurerm_network_security_rule.custom) == 0
    error_message = "The four baseline rules, and no custom rules, should exist by default."
  }

  assert {
    condition     = azurerm_network_security_rule.default["DEFAULT-Deny-Incoming-CatchAll"].access == "Deny" && azurerm_network_security_rule.default["DEFAULT-Deny-Incoming-CatchAll"].priority == 4096
    error_message = "The baseline should end with a deny-all inbound rule."
  }

  assert {
    condition     = alltrue([for r in azurerm_network_security_rule.default : contains(["VirtualNetwork", "AzureLoadBalancer"], r.source_address_prefix) if r.access == "Allow"])
    error_message = "Baseline allow rules should only admit traffic from the virtual network."
  }

  assert {
    condition     = length(azurerm_monitor_diagnostic_setting.this.enabled_log) == 1
    error_message = "Diagnostics should be sent to Log Analytics."
  }
}

run "custom_rules" {
  command = plan

  variables {
    rules = {
      Inbound-HTTPS = {
        priority                     = 120
        direction                    = "Inbound"
        access                       = "Allow"
        protocol                     = "Tcp"
        destination_port_ranges      = ["443"]
        source_address_prefixes      = ["10.0.0.0/8"]
        destination_address_prefixes = ["10.0.1.0/24"]
        description                  = "Allow HTTPS from the internal network"
      }
      Inbound-Web-From-Gateway = {
        priority                = 130
        direction               = "Inbound"
        access                  = "Allow"
        protocol                = "Tcp"
        destination_port_ranges = ["80", "443"]
        source_address_prefixes = ["10.0.2.0/24", "10.0.3.0/24"]
      }
      Outbound-Sql-To-Database-Tier = {
        priority                                   = 110
        direction                                  = "Outbound"
        access                                     = "Allow"
        protocol                                   = "Tcp"
        destination_port_ranges                    = ["1433"]
        destination_application_security_group_ids = ["/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Network/applicationSecurityGroups/database"]
      }
    }
  }

  assert {
    condition     = length(azurerm_network_security_rule.custom) == 3 && length(azurerm_network_security_rule.default) == 5
    error_message = "Custom rules are added next to the baseline rules."
  }

  assert {
    condition     = azurerm_network_security_rule.custom["Inbound-HTTPS"].destination_port_range == "443" && azurerm_network_security_rule.custom["Inbound-HTTPS"].destination_port_ranges == null && azurerm_network_security_rule.custom["Inbound-HTTPS"].source_address_prefix == "10.0.0.0/8"
    error_message = "A single port or address should use the singular argument."
  }

  assert {
    condition     = length(azurerm_network_security_rule.custom["Inbound-Web-From-Gateway"].destination_port_ranges) == 2 && azurerm_network_security_rule.custom["Inbound-Web-From-Gateway"].destination_port_range == null && length(azurerm_network_security_rule.custom["Inbound-Web-From-Gateway"].source_address_prefixes) == 2
    error_message = "Several ports or addresses should use the plural argument."
  }

  assert {
    condition     = azurerm_network_security_rule.custom["Inbound-Web-From-Gateway"].source_port_range == "*" && azurerm_network_security_rule.custom["Inbound-Web-From-Gateway"].destination_address_prefix == "*"
    error_message = "Omitted ports and addresses should default to any."
  }

  assert {
    condition     = length(azurerm_network_security_rule.custom["Outbound-Sql-To-Database-Tier"].destination_application_security_group_ids) == 1 && azurerm_network_security_rule.custom["Outbound-Sql-To-Database-Tier"].destination_address_prefix == null
    error_message = "An application security group should replace the address prefix on that side."
  }
}

run "custom_rules_only" {
  command = plan

  variables {
    default_rules_enabled = false
    rules = {
      Deny-All-Inbound = {
        priority  = 4096
        direction = "Inbound"
        access    = "Deny"
      }
    }
  }

  assert {
    condition     = length(azurerm_network_security_rule.default) == 0 && azurerm_network_security_rule.custom["Deny-All-Inbound"].priority == 4096
    error_message = "Without the baseline, its priorities are free for custom rules."
  }
}

run "rejects_priority_taken_by_baseline" {
  command = plan

  variables {
    rules = {
      Allow-SSH = {
        priority                = 1001
        direction               = "Inbound"
        access                  = "Allow"
        protocol                = "Tcp"
        destination_port_ranges = ["22"]
      }
    }
  }

  expect_failures = [var.rules]
}

run "rejects_duplicate_priority_in_one_direction" {
  command = plan

  variables {
    rules = {
      First  = { priority = 200, direction = "Inbound", access = "Allow" }
      Second = { priority = 200, direction = "Inbound", access = "Deny" }
    }
  }

  expect_failures = [var.rules]
}

run "rejects_priority_out_of_range" {
  command = plan

  variables {
    rules = {
      Too-Low = { priority = 50, direction = "Inbound", access = "Allow" }
    }
  }

  expect_failures = [var.rules]
}

run "rejects_unknown_direction" {
  command = plan

  variables {
    rules = {
      Sideways = { priority = 200, direction = "Both", access = "Allow" }
    }
  }

  expect_failures = [var.rules]
}
