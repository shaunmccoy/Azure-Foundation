# Offline tests: no Azure credentials needed. Run with `terraform test`.
mock_provider "azurerm" {
  mock_resource "azurerm_cognitive_account" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.CognitiveServices/accounts/example-language"
    }
  }
}

variables {
  name                       = "Example-Language"
  resource_group_name        = "rg"
  location                   = "centralus"
  kind                       = "TextAnalytics"
  log_analytics_workspace_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.OperationalInsights/workspaces/logs"
}

run "defaults" {
  command = plan

  assert {
    condition     = !azurerm_cognitive_account.this.local_auth_enabled
    error_message = "Access keys should be disabled by default."
  }

  assert {
    condition     = !azurerm_cognitive_account.this.public_network_access_enabled && azurerm_cognitive_account.this.network_acls[0].default_action == "Deny"
    error_message = "Public network access should be off and the firewall should deny by default."
  }

  assert {
    condition     = azurerm_cognitive_account.this.custom_subdomain_name == "example-language"
    error_message = "The custom subdomain should default to the lower-cased name."
  }

  assert {
    condition     = azurerm_cognitive_account.this.identity[0].type == "SystemAssigned"
    error_message = "The account should have a system-assigned identity."
  }

  assert {
    condition     = length(azurerm_private_endpoint.this) == 0 && length(azurerm_cognitive_account.this.customer_managed_key) == 0
    error_message = "Private endpoint and customer-managed key are opt-in."
  }
}

run "private_endpoint_and_role_assignment" {
  command = plan

  variables {
    private_endpoint = {
      subnet_id            = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/vnet/subnets/PrivateLink"
      private_dns_zone_ids = ["/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Network/privateDnsZones/privatelink.cognitiveservices.azure.com"]
    }

    role_assignments = {
      app = { principal_id = "00000000-0000-0000-0000-0000000000aa", role_definition_name = "Cognitive Services User" }
    }
  }

  assert {
    condition     = length(azurerm_private_endpoint.this) == 1 && azurerm_private_endpoint.this[0].private_service_connection[0].subresource_names[0] == "account"
    error_message = "A private endpoint for the account sub-resource should be created."
  }

  assert {
    condition     = length(azurerm_private_endpoint.this[0].private_dns_zone_group) == 1
    error_message = "The private endpoint should register in the given DNS zone."
  }

  assert {
    condition     = azurerm_role_assignment.this["app"].role_definition_name == "Cognitive Services User"
    error_message = "The role assignment should be created on the account."
  }
}

run "openai_with_firewall_exceptions_and_customer_key" {
  command = plan

  variables {
    kind                               = "OpenAI"
    public_network_access_enabled      = true
    outbound_network_access_restricted = true
    allowed_fqdns                      = ["search.example.com"]
    identity_ids                       = ["/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.ManagedIdentity/userAssignedIdentities/example-identity"]

    network_acls = {
      ip_rules   = ["192.0.2.0/24"]
      subnet_ids = ["/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/vnet/subnets/Apps"]
      bypass     = "AzureServices"
    }

    customer_managed_key = {
      key_vault_key_id   = "https://example-kv.vault.azure.net/keys/cognitive/00000000000000000000000000000001"
      identity_client_id = "00000000-0000-0000-0000-0000000000ab"
    }
  }

  assert {
    condition     = azurerm_cognitive_account.this.network_acls[0].default_action == "Deny" && length(azurerm_cognitive_account.this.network_acls[0].virtual_network_rules) == 1
    error_message = "The firewall should still deny by default, with the listed exceptions."
  }

  assert {
    condition     = azurerm_cognitive_account.this.identity[0].type == "SystemAssigned, UserAssigned"
    error_message = "Both identity kinds should be attached when identity_ids is set."
  }

  assert {
    condition     = azurerm_cognitive_account.this.outbound_network_access_restricted && length(azurerm_cognitive_account.this.fqdns) == 1
    error_message = "Outbound access should be limited to the allowed hosts."
  }

  assert {
    condition     = length(azurerm_cognitive_account.this.customer_managed_key) == 1
    error_message = "The customer-managed key should be configured."
  }
}

run "rejects_customer_key_without_user_assigned_identity" {
  command = plan

  variables {
    customer_managed_key = {
      key_vault_key_id   = "https://example-kv.vault.azure.net/keys/cognitive/00000000000000000000000000000001"
      identity_client_id = "00000000-0000-0000-0000-0000000000ab"
    }
  }

  expect_failures = [var.customer_managed_key]
}

run "rejects_unknown_firewall_bypass" {
  command = plan

  variables {
    network_acls = {
      bypass = "Logging"
    }
  }

  expect_failures = [var.network_acls]
}
