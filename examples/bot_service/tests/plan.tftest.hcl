# Offline tests: no Azure credentials needed. Run with `terraform test`.
# The mocked IDs are known at plan time, so the provider checks that every ID handed from one
# module to the next has the right shape.
mock_provider "azurerm" {
  mock_resource "azurerm_log_analytics_workspace" {
    override_during = plan
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.OperationalInsights/workspaces/logs"
    }
  }

  mock_resource "azurerm_user_assigned_identity" {
    override_during = plan
    defaults = {
      id           = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.ManagedIdentity/userAssignedIdentities/EXAMPLE-LAB-BOT-IDENTITY"
      client_id    = "00000000-0000-0000-0000-000000000011"
      principal_id = "00000000-0000-0000-0000-000000000012"
    }
  }

  mock_resource "azurerm_bot_service_azure_bot" {
    override_during = plan
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.BotService/botServices/example-lab-bot-01"
    }
  }
}

variables {
  subscription_id = "00000000-0000-0000-0000-000000000000"
  tenant_id       = "00000000-0000-0000-0000-000000000001"
  bot_name        = "example-lab-bot-01"
  bot_endpoint    = "https://example-bot.example.com/api/messages"
}

run "plans" {
  command = plan

  assert {
    condition     = azurerm_resource_group.this.name == "EXAMPLE-LAB-BOT-RG"
    error_message = "Unexpected resource group name."
  }

  assert {
    condition     = module.bot.name == "example-lab-bot-01" && output.bot_identity_client_id == "00000000-0000-0000-0000-000000000011"
    error_message = "The bot should be registered under bot_name with the managed identity's client ID."
  }
}

run "plans_without_endpoint" {
  command = plan

  variables {
    bot_endpoint = null
  }

  assert {
    condition     = module.bot.name == "example-lab-bot-01"
    error_message = "The bot should plan before its application has a URL."
  }
}
