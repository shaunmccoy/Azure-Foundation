# Offline tests: no Azure credentials needed. Run with `terraform test`.
mock_provider "azurerm" {
  mock_resource "azurerm_service_plan" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Web/serverFarms/example-plan"
    }
  }
}

variables {
  name                       = "example-plan"
  resource_group_name        = "rg"
  location                   = "centralus"
  log_analytics_workspace_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.OperationalInsights/workspaces/logs"
}

run "defaults" {
  command = plan

  assert {
    condition     = azurerm_service_plan.this.os_type == "Linux" && azurerm_service_plan.this.sku_name == "P1v3"
    error_message = "Defaults should be a Linux Premium v3 plan."
  }

  assert {
    condition     = azurerm_service_plan.this.zone_balancing_enabled && azurerm_service_plan.this.worker_count == 3
    error_message = "The plan should be zone-balanced with one instance per zone by default."
  }
}

run "isolated_plan_in_app_service_environment" {
  command = plan

  variables {
    os_type                    = "Windows"
    sku_name                   = "I1v2"
    app_service_environment_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Web/hostingEnvironments/example-ase"
  }

  assert {
    condition     = azurerm_service_plan.this.app_service_environment_id != null && azurerm_service_plan.this.os_type == "Windows"
    error_message = "The plan should be placed in the App Service Environment."
  }
}

run "standard_sku_without_zones" {
  command = plan

  variables {
    sku_name               = "S1"
    worker_count           = 1
    zone_balancing_enabled = false
  }

  assert {
    condition     = !azurerm_service_plan.this.zone_balancing_enabled
    error_message = "Zone balancing should be off when the caller turns it off."
  }
}

run "rejects_zone_balancing_on_unsupported_sku" {
  command = plan

  variables {
    sku_name = "S1"
  }

  expect_failures = [var.zone_balancing_enabled]
}

run "rejects_zone_balancing_with_one_instance" {
  command = plan

  variables {
    worker_count = 1
  }

  expect_failures = [var.zone_balancing_enabled]
}

run "rejects_unknown_os_type" {
  command = plan

  variables {
    os_type = "Solaris"
  }

  expect_failures = [var.os_type]
}
