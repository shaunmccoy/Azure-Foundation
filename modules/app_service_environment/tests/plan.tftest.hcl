# Offline tests: no Azure credentials needed. Run with `terraform test`.
mock_provider "azurerm" {
  mock_resource "azurerm_app_service_environment_v3" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Web/hostingEnvironments/example-ase"
    }
  }
}

variables {
  name                       = "example-ase"
  resource_group_name        = "rg"
  subnet_id                  = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/vnet/subnets/AppServiceEnvironment"
  log_analytics_workspace_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.OperationalInsights/workspaces/logs"
}

run "defaults" {
  command = plan

  assert {
    condition     = azurerm_app_service_environment_v3.this.internal_load_balancing_mode == "Web, Publishing"
    error_message = "The environment should be internal (ILB) by default."
  }

  assert {
    condition     = azurerm_app_service_environment_v3.this.zone_redundant
    error_message = "The environment should be zone-redundant by default."
  }

  assert {
    condition     = !azurerm_app_service_environment_v3.this.remote_debugging_enabled && !azurerm_app_service_environment_v3.this.allow_new_private_endpoint_connections
    error_message = "Remote debugging and new private endpoint connections should be off."
  }

  assert {
    condition = {
      for s in azurerm_app_service_environment_v3.this.cluster_setting : s.name => s.value
      } == {
      "DisableTls1.0"      = "1"
      "InternalEncryption" = "true"
    }
    error_message = "TLS 1.0/1.1 should be disabled and internal encryption enabled."
  }
}

run "external_on_dedicated_hosts_with_extra_settings" {
  command = plan

  variables {
    internal_load_balancing_mode = "None"
    zone_redundant               = false
    dedicated_host_count         = 2

    cluster_settings = {
      "FrontEndSSLCipherSuiteOrder" = "TLS_ECDHE_RSA_WITH_AES_256_GCM_SHA384,TLS_ECDHE_RSA_WITH_AES_128_GCM_SHA256"
    }
  }

  assert {
    condition     = azurerm_app_service_environment_v3.this.internal_load_balancing_mode == "None" && azurerm_app_service_environment_v3.this.dedicated_host_count == 2
    error_message = "The environment should be external and on dedicated hosts."
  }

  assert {
    condition     = length(azurerm_app_service_environment_v3.this.cluster_setting) == 3
    error_message = "Caller cluster settings should be merged with the defaults."
  }
}

run "rejects_dedicated_hosts_with_zone_redundancy" {
  command = plan

  variables {
    dedicated_host_count = 2
  }

  expect_failures = [var.dedicated_host_count]
}

run "rejects_unknown_load_balancing_mode" {
  command = plan

  variables {
    internal_load_balancing_mode = "Web"
  }

  expect_failures = [var.internal_load_balancing_mode]
}
