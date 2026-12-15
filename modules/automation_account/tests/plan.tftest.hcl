# Offline tests: no Azure credentials needed. Run with `terraform test`.
mock_provider "azurerm" {
  mock_resource "azurerm_automation_account" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Automation/automationAccounts/example-automation"
    }
  }
}

variables {
  name                       = "example-automation"
  resource_group_name        = "rg"
  location                   = "centralus"
  log_analytics_workspace_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.OperationalInsights/workspaces/logs"
}

run "defaults" {
  command = plan

  assert {
    condition     = azurerm_automation_account.this.identity[0].type == "SystemAssigned"
    error_message = "The account should have a system-assigned identity."
  }

  assert {
    condition     = !azurerm_automation_account.this.local_authentication_enabled && !azurerm_automation_account.this.public_network_access_enabled
    error_message = "Key-based authentication and public network access should be off by default."
  }

  assert {
    condition     = length(azurerm_automation_runbook.this) == 0 && length(azurerm_automation_schedule.this) == 0 && length(azurerm_private_endpoint.this) == 0
    error_message = "No runbooks, schedules or private endpoints unless asked for."
  }

  assert {
    condition     = length(azurerm_monitor_diagnostic_setting.this.enabled_log) == 1
    error_message = "Diagnostics should be sent to Log Analytics."
  }
}

run "runbooks_with_schedules_on_a_hybrid_worker_group" {
  command = plan

  variables {
    identity_ids              = ["/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.ManagedIdentity/userAssignedIdentities/automation"]
    hybrid_worker_group_names = ["example-workers"]

    runbooks = {
      Remove-StaleSnapshots = {
        runbook_type = "PowerShell72"
        content      = "param([int]$olderthandays = 30)\nConnect-AzAccount -Identity | Out-Null"
        run_on       = "example-workers"
        schedules = {
          weekly = {
            frequency  = "Week"
            interval   = 1
            week_days  = ["Monday"]
            parameters = { olderthandays = "14" }
          }
          month-end = {
            frequency  = "Month"
            interval   = 1
            month_days = [-1]
          }
        }
      }
      Get-Inventory = {
        runbook_type = "Python3"
        content      = "print('inventory')"
      }
    }
  }

  assert {
    condition     = azurerm_automation_account.this.identity[0].type == "SystemAssigned, UserAssigned"
    error_message = "User-assigned identities are added alongside the system-assigned one."
  }

  assert {
    condition     = length(azurerm_automation_runbook.this) == 2 && length(azurerm_automation_hybrid_runbook_worker_group.this) == 1
    error_message = "One runbook per map entry and one hybrid worker group per name."
  }

  assert {
    condition     = sort(keys(azurerm_automation_schedule.this)) == tolist(["Remove-StaleSnapshots/month-end", "Remove-StaleSnapshots/weekly"])
    error_message = "Each runbook schedule should become one schedule with a static key."
  }

  assert {
    condition     = azurerm_automation_schedule.this["Remove-StaleSnapshots/weekly"].name == "Remove-StaleSnapshots-weekly"
    error_message = "Schedule names are prefixed with the runbook name, because schedules are account-wide."
  }

  assert {
    condition     = length(azurerm_automation_runbook.this["Remove-StaleSnapshots"].job_schedule) == 2 && alltrue([for j in azurerm_automation_runbook.this["Remove-StaleSnapshots"].job_schedule : j.run_on == "example-workers"])
    error_message = "The runbook should be linked to both schedules and run on its hybrid worker group."
  }

  assert {
    condition     = !azurerm_automation_runbook.this["Get-Inventory"].log_verbose && azurerm_automation_runbook.this["Get-Inventory"].log_progress
    error_message = "Verbose logging is off and progress logging on unless overridden."
  }
}

run "private_endpoints" {
  command = plan

  variables {
    private_endpoints = {
      Webhook = {
        subnet_id            = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/vnet/subnets/PrivateLink"
        private_dns_zone_ids = ["/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Network/privateDnsZones/privatelink.azure-automation.net"]
      }
      DSCAndHybridWorker = {
        subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/vnet/subnets/PrivateLink"
      }
    }
  }

  assert {
    condition     = azurerm_private_endpoint.this["Webhook"].private_service_connection[0].subresource_names == tolist(["Webhook"])
    error_message = "Each private endpoint should target the sub-resource it is keyed by."
  }

  assert {
    condition     = length(azurerm_private_endpoint.this["Webhook"].private_dns_zone_group) == 1 && length(azurerm_private_endpoint.this["DSCAndHybridWorker"].private_dns_zone_group) == 0
    error_message = "A DNS zone group is created only when zone IDs are passed."
  }
}

run "rejects_unknown_private_endpoint_subresource" {
  command = plan

  variables {
    private_endpoints = {
      account = {
        subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/vnet/subnets/PrivateLink"
      }
    }
  }

  expect_failures = [var.private_endpoints]
}

run "rejects_unknown_runbook_type" {
  command = plan

  variables {
    runbooks = {
      Example = {
        runbook_type = "Bash"
        content      = "echo example"
      }
    }
  }

  expect_failures = [var.runbooks]
}

run "rejects_mixed_case_schedule_parameters" {
  command = plan

  variables {
    runbooks = {
      Example = {
        runbook_type = "PowerShell72"
        content      = "param([string]$ResourceGroup)"
        schedules = {
          daily = {
            frequency  = "Day"
            parameters = { ResourceGroup = "rg" }
          }
        }
      }
    }
  }

  expect_failures = [var.runbooks]
}

run "rejects_short_name" {
  command = plan

  variables {
    name = "auto"
  }

  expect_failures = [var.name]
}
