# Offline tests: no Azure credentials needed. Run with `terraform test`.
mock_provider "azurerm" {
  mock_resource "azurerm_recovery_services_vault" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.RecoveryServices/vaults/example-vault"
    }
  }
}

variables {
  name                       = "example-vault"
  resource_group_name        = "rg"
  location                   = "centralus"
  log_analytics_workspace_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.OperationalInsights/workspaces/logs"
}

run "defaults" {
  command = plan

  assert {
    condition     = azurerm_recovery_services_vault.this.storage_mode_type == "GeoRedundant" && azurerm_recovery_services_vault.this.cross_region_restore_enabled
    error_message = "Backups should be geo-redundant with cross-region restore by default."
  }

  assert {
    condition     = azurerm_recovery_services_vault.this.immutability == "Unlocked"
    error_message = "Immutability should be on (unlocked) by default."
  }

  assert {
    condition     = azurerm_recovery_services_vault.this.identity[0].type == "SystemAssigned"
    error_message = "The vault should have a system-assigned identity."
  }

  assert {
    condition     = azurerm_monitor_diagnostic_setting.this.log_analytics_destination_type == "Dedicated" && length(azurerm_monitor_diagnostic_setting.this.enabled_log) == 1
    error_message = "Diagnostics should go to resource-specific tables in Log Analytics."
  }
}

run "zone_redundant_storage_has_no_cross_region_restore" {
  command = plan

  variables {
    storage_mode_type = "ZoneRedundant"
  }

  assert {
    condition     = azurerm_recovery_services_vault.this.storage_mode_type == "ZoneRedundant" && !azurerm_recovery_services_vault.this.cross_region_restore_enabled
    error_message = "Cross-region restore must be off when storage is not geo-redundant."
  }
}

run "locked_immutability" {
  command = plan

  variables {
    immutability                 = "Locked"
    cross_region_restore_enabled = false
  }

  assert {
    condition     = azurerm_recovery_services_vault.this.immutability == "Locked" && !azurerm_recovery_services_vault.this.cross_region_restore_enabled
    error_message = "immutability and cross_region_restore_enabled should be passed through."
  }
}
