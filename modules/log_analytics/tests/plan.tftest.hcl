# Offline tests: no Azure credentials needed. Run with `terraform test`.
mock_provider "azurerm" {
  mock_resource "azurerm_log_analytics_workspace" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.OperationalInsights/workspaces/example-logs"
    }
  }
}

variables {
  name                = "example-logs"
  resource_group_name = "rg"
  location            = "centralus"
}

run "defaults" {
  command = plan

  assert {
    condition     = !azurerm_log_analytics_workspace.this.local_authentication_enabled
    error_message = "Shared-key authentication must stay off."
  }

  assert {
    condition     = azurerm_log_analytics_workspace.this.sku == "PerGB2018" && azurerm_log_analytics_workspace.this.retention_in_days == 365 && azurerm_log_analytics_workspace.this.daily_quota_gb == -1
    error_message = "Defaults should be pay-as-you-go, one year of retention and no ingestion cap."
  }

  assert {
    condition     = length(azurerm_sentinel_log_analytics_workspace_onboarding.this) == 1 && length(azurerm_log_analytics_solution.this) == 0
    error_message = "Sentinel is onboarded by default and no gallery solutions are added."
  }
}

run "commitment_tier_without_sentinel" {
  command = plan

  variables {
    sku                                = "CapacityReservation"
    reservation_capacity_in_gb_per_day = 100
    sentinel_enabled                   = false
  }

  assert {
    condition     = azurerm_log_analytics_workspace.this.sku == "CapacityReservation" && azurerm_log_analytics_workspace.this.reservation_capacity_in_gb_per_day == 100
    error_message = "The commitment tier and its capacity should be passed through."
  }

  assert {
    condition     = length(azurerm_sentinel_log_analytics_workspace_onboarding.this) == 0
    error_message = "sentinel_enabled = false should skip Sentinel onboarding."
  }
}

run "solutions" {
  command = plan

  variables {
    solutions = {
      SQLVulnerabilityAssessment = {
        product = "OMSGallery/SQLVulnerabilityAssessment"
      }
    }
  }

  assert {
    condition     = azurerm_log_analytics_solution.this["SQLVulnerabilityAssessment"].plan[0].product == "OMSGallery/SQLVulnerabilityAssessment" && azurerm_log_analytics_solution.this["SQLVulnerabilityAssessment"].plan[0].publisher == "Microsoft"
    error_message = "Each solutions entry should become one solution, published by Microsoft unless stated."
  }

  assert {
    condition     = azurerm_log_analytics_solution.this["SQLVulnerabilityAssessment"].workspace_name == "example-logs"
    error_message = "Solutions should be attached to this workspace."
  }
}

run "rejects_retention_out_of_range" {
  command = plan

  variables {
    retention_in_days = 7
  }

  expect_failures = [var.retention_in_days]
}

run "rejects_retired_sku" {
  command = plan

  variables {
    sku = "Free"
  }

  expect_failures = [var.sku]
}

run "rejects_commitment_tier_without_capacity" {
  command = plan

  variables {
    sku = "CapacityReservation"
  }

  expect_failures = [var.reservation_capacity_in_gb_per_day]
}
