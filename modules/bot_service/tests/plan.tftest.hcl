# Offline tests: no Azure credentials needed. Run with `terraform test`.
mock_provider "azurerm" {
  mock_resource "azurerm_bot_service_azure_bot" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.BotService/botServices/example-bot"
    }
  }
}

variables {
  name                       = "example-bot"
  resource_group_name        = "rg"
  endpoint                   = "https://example-bot.example.com/api/messages"
  microsoft_app_id           = "00000000-0000-0000-0000-000000000011"
  microsoft_app_tenant_id    = "00000000-0000-0000-0000-000000000012"
  microsoft_app_msi_id       = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.ManagedIdentity/userAssignedIdentities/example-bot-identity"
  log_analytics_workspace_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.OperationalInsights/workspaces/logs"
}

run "defaults" {
  command = plan

  assert {
    condition     = azurerm_bot_service_azure_bot.this.microsoft_app_type == "UserAssignedMSI" && azurerm_bot_service_azure_bot.this.location == "global"
    error_message = "The bot should be global and use a user-assigned identity by default."
  }

  assert {
    condition     = !azurerm_bot_service_azure_bot.this.public_network_access_enabled && !azurerm_bot_service_azure_bot.this.local_authentication_enabled
    error_message = "Public network access and local authentication should be off by default."
  }

  assert {
    condition     = azurerm_bot_service_azure_bot.this.display_name == "example-bot"
    error_message = "display_name should default to name."
  }

  assert {
    condition     = length(azurerm_private_endpoint.this) == 0
    error_message = "No private endpoint should be created unless asked for."
  }
}

run "private_endpoints" {
  command = plan

  variables {
    private_endpoint_location = "centralus"

    private_endpoints = {
      Bot = {
        subnet_id            = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/vnet/subnets/PrivateLink"
        private_dns_zone_ids = ["/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Network/privateDnsZones/privatelink.directline.botframework.com"]
      }
      Token = {
        subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/vnet/subnets/PrivateLink"
      }
    }
  }

  assert {
    condition     = length(azurerm_private_endpoint.this) == 2 && azurerm_private_endpoint.this["Bot"].location == "centralus"
    error_message = "One private endpoint per sub-resource, in the private endpoint region."
  }

  assert {
    condition     = length(azurerm_private_endpoint.this["Bot"].private_dns_zone_group) == 1 && length(azurerm_private_endpoint.this["Token"].private_dns_zone_group) == 0
    error_message = "A DNS zone group should exist only where zone IDs were given."
  }
}

run "single_tenant_app_registration" {
  command = plan

  variables {
    microsoft_app_type            = "SingleTenant"
    microsoft_app_msi_id          = null
    public_network_access_enabled = true
  }

  assert {
    condition     = azurerm_bot_service_azure_bot.this.microsoft_app_type == "SingleTenant" && azurerm_bot_service_azure_bot.this.public_network_access_enabled
    error_message = "The bot should use the app registration and be publicly reachable."
  }
}

run "rejects_multi_tenant" {
  command = plan

  variables {
    microsoft_app_type   = "MultiTenant"
    microsoft_app_msi_id = null
  }

  expect_failures = [var.microsoft_app_type]
}

run "rejects_managed_identity_without_identity_id" {
  command = plan

  variables {
    microsoft_app_msi_id = null
  }

  expect_failures = [var.microsoft_app_msi_id]
}

run "rejects_private_endpoints_without_location" {
  command = plan

  variables {
    private_endpoints = {
      Bot = {
        subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/vnet/subnets/PrivateLink"
      }
    }
  }

  expect_failures = [var.private_endpoint_location]
}

run "rejects_plain_http_endpoint" {
  command = plan

  variables {
    endpoint = "http://example-bot.example.com/api/messages"
  }

  expect_failures = [var.endpoint]
}
