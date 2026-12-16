# Offline tests: no Azure credentials needed. Run with `terraform test`.
mock_provider "azurerm" {
  mock_resource "azurerm_container_registry" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.ContainerRegistry/registries/exampleacr"
    }
  }
}

variables {
  name                       = "exampleacr"
  resource_group_name        = "rg"
  location                   = "centralus"
  log_analytics_workspace_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.OperationalInsights/workspaces/logs"

  private_endpoint = {
    subnet_id            = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/vnet/subnets/PrivateLink"
    private_dns_zone_ids = ["/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Network/privateDnsZones/privatelink.azurecr.io"]
  }
}

run "private_premium_by_default" {
  command = plan

  assert {
    condition     = azurerm_container_registry.this.sku == "Premium" && azurerm_container_registry.this.zone_redundancy_enabled
    error_message = "Defaults should be Premium and zone redundant."
  }

  assert {
    condition     = !azurerm_container_registry.this.admin_enabled && !azurerm_container_registry.this.anonymous_pull_enabled
    error_message = "The admin account and anonymous pull must stay off."
  }

  assert {
    condition     = !azurerm_container_registry.this.public_network_access_enabled
    error_message = "Public network access should be off by default."
  }

  assert {
    condition     = azurerm_private_endpoint.this[0].private_service_connection[0].subresource_names == tolist(["registry"])
    error_message = "The private endpoint should target the registry sub-resource."
  }

  assert {
    condition     = length(azurerm_monitor_diagnostic_setting.this.enabled_log) == 1
    error_message = "Diagnostics should be sent to Log Analytics."
  }
}

run "georeplication_and_rbac" {
  command = plan

  variables {
    georeplications = {
      eastus2 = {}
      westus  = { zone_redundancy_enabled = false }
    }
    role_assignments = {
      build_agents_push = {
        principal_id         = "00000000-0000-0000-0000-000000000011"
        role_definition_name = "AcrPush"
        principal_type       = "ServicePrincipal"
      }
    }
  }

  assert {
    condition     = [for r in azurerm_container_registry.this.georeplications : r.location] == ["eastus2", "westus"]
    error_message = "One replica per georeplications key, in alphabetical order."
  }

  assert {
    condition     = azurerm_container_registry.this.georeplications[0].zone_redundancy_enabled && !azurerm_container_registry.this.georeplications[1].zone_redundancy_enabled
    error_message = "Replicas are zone redundant unless switched off per region."
  }

  assert {
    condition     = azurerm_role_assignment.this["build_agents_push"].role_definition_name == "AcrPush"
    error_message = "Each role_assignments entry should become one role assignment on the registry."
  }
}

run "standard_sku_is_explicitly_public" {
  command = plan

  variables {
    sku                           = "Standard"
    public_network_access_enabled = true
    private_endpoint              = null
  }

  assert {
    condition     = !azurerm_container_registry.this.zone_redundancy_enabled && length(azurerm_private_endpoint.this) == 0
    error_message = "Standard registries have neither zone redundancy nor a private endpoint."
  }

  assert {
    condition     = !azurerm_container_registry.this.admin_enabled
    error_message = "The admin account stays off on every SKU."
  }
}

run "rejects_non_premium_without_public_access" {
  command = plan

  variables {
    sku              = "Basic"
    private_endpoint = null
  }

  expect_failures = [var.public_network_access_enabled]
}

run "rejects_private_endpoint_below_premium" {
  command = plan

  variables {
    sku                           = "Standard"
    public_network_access_enabled = true
  }

  expect_failures = [var.private_endpoint]
}

run "rejects_georeplication_below_premium" {
  command = plan

  variables {
    sku                           = "Standard"
    public_network_access_enabled = true
    private_endpoint              = null
    georeplications               = { eastus2 = {} }
  }

  expect_failures = [var.georeplications]
}

run "rejects_replica_in_home_region" {
  command = plan

  variables {
    georeplications = { centralus = {} }
  }

  expect_failures = [var.georeplications]
}

run "rejects_invalid_name" {
  command = plan

  variables {
    name = "example-acr"
  }

  expect_failures = [var.name]
}
