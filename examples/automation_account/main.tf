# An Automation account with one PowerShell runbook on a weekly and a monthly schedule.
# The runbook runs in the Azure sandbox and signs in with the account's managed identity.

resource "azurerm_resource_group" "this" {
  name     = "${var.name_prefix}-AUTOMATION-RG"
  location = var.location
  tags     = var.tags
}

module "log_analytics" {
  source = "../../modules/log_analytics"

  name                = "${var.name_prefix}-LOGS"
  resource_group_name = azurerm_resource_group.this.name
  location            = var.location
  retention_in_days   = 30
  sentinel_enabled    = false
  tags                = var.tags
}

module "automation_account" {
  source = "../../modules/automation_account"

  name                       = "${var.name_prefix}-AUTOMATION"
  resource_group_name        = azurerm_resource_group.this.name
  location                   = var.location
  log_analytics_workspace_id = module.log_analytics.id
  tags                       = var.tags

  runbooks = {
    Get-ResourceGroupSummary = {
      runbook_type = "PowerShell72"
      description  = "Lists the resource groups the account's identity can read."
      content      = file("${path.module}/runbooks/Get-ResourceGroupSummary.ps1")

      schedules = {
        weekly = {
          frequency  = "Week"
          week_days  = ["Monday"]
          parameters = { nameprefix = var.name_prefix }
        }
        monthly = {
          frequency  = "Month"
          month_days = [15, -1]
        }
      }
    }
  }
}

# A runbook sees only what the account's identity has been granted.
resource "azurerm_role_assignment" "runbook_reader" {
  scope                = azurerm_resource_group.this.id
  role_definition_name = "Reader"
  principal_id         = module.automation_account.principal_id
  principal_type       = "ServicePrincipal"
}
