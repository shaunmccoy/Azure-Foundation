# Offline tests: no Azure credentials needed. Run with `terraform test`.
mock_provider "azurerm" {
  mock_resource "azurerm_linux_web_app" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Web/sites/example-web-app"
    }
  }

  mock_resource "azurerm_windows_web_app" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Web/sites/example-web-app"
    }
  }
}

variables {
  name                       = "example-web-app"
  resource_group_name        = "rg"
  location                   = "centralus"
  service_plan_id            = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Web/serverFarms/example-plan"
  log_analytics_workspace_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.OperationalInsights/workspaces/logs"
}

run "linux_defaults" {
  command = plan

  assert {
    condition     = length(azurerm_linux_web_app.this) == 1 && length(azurerm_windows_web_app.this) == 0
    error_message = "A Linux web app should be created by default."
  }

  assert {
    condition     = azurerm_linux_web_app.this[0].https_only && azurerm_linux_web_app.this[0].site_config[0].minimum_tls_version == "1.2" && azurerm_linux_web_app.this[0].site_config[0].scm_minimum_tls_version == "1.2"
    error_message = "The app and its SCM site should be HTTPS only with TLS 1.2 minimum."
  }

  assert {
    condition     = azurerm_linux_web_app.this[0].site_config[0].ftps_state == "Disabled" && !azurerm_linux_web_app.this[0].ftp_publish_basic_authentication_enabled && !azurerm_linux_web_app.this[0].webdeploy_publish_basic_authentication_enabled
    error_message = "FTP and basic-auth publishing should be disabled."
  }

  assert {
    condition     = !azurerm_linux_web_app.this[0].public_network_access_enabled
    error_message = "Public network access should be off by default."
  }

  assert {
    condition     = azurerm_linux_web_app.this[0].identity[0].type == "SystemAssigned"
    error_message = "The app should have a system-assigned identity."
  }

  assert {
    condition     = azurerm_linux_web_app.this[0].site_config[0].ip_restriction_default_action == "Allow" && length(azurerm_private_endpoint.this) == 0
    error_message = "No access restrictions or private endpoint unless asked for."
  }
}

run "linux_container_with_private_endpoint" {
  command = plan

  variables {
    health_check_path         = "/healthz"
    virtual_network_subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/vnet/subnets/AppIntegration"

    application_stack = {
      docker_image_name   = "example/app:1.0"
      docker_registry_url = "https://exampleregistry.azurecr.io"
    }

    private_endpoint = {
      subnet_id            = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/vnet/subnets/PrivateLink"
      private_dns_zone_ids = ["/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Network/privateDnsZones/privatelink.azurewebsites.net"]
    }
  }

  assert {
    condition     = azurerm_linux_web_app.this[0].site_config[0].container_registry_use_managed_identity
    error_message = "Container images should be pulled with the managed identity."
  }

  assert {
    condition     = azurerm_linux_web_app.this[0].site_config[0].health_check_path == "/healthz" && azurerm_linux_web_app.this[0].site_config[0].health_check_eviction_time_in_min == 10
    error_message = "The health check should be configured with its eviction time."
  }

  assert {
    condition     = length(azurerm_private_endpoint.this) == 1 && azurerm_private_endpoint.this[0].private_service_connection[0].subresource_names[0] == "sites"
    error_message = "A private endpoint for the sites sub-resource should be created."
  }
}

run "windows_dotnet_public_behind_front_door" {
  command = plan

  variables {
    os_type                       = "Windows"
    public_network_access_enabled = true
    application_stack             = { dotnet_version = "v8.0" }
    identity_ids                  = ["/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.ManagedIdentity/userAssignedIdentities/example-identity"]

    ip_restrictions = {
      front-door = {
        priority       = 100
        service_tag    = "AzureFrontDoor.Backend"
        front_door_ids = ["00000000-0000-0000-0000-000000000021"]
      }
    }
  }

  assert {
    condition     = length(azurerm_windows_web_app.this) == 1 && length(azurerm_linux_web_app.this) == 0
    error_message = "os_type = Windows should create a Windows web app only."
  }

  assert {
    condition     = azurerm_windows_web_app.this[0].https_only && azurerm_windows_web_app.this[0].site_config[0].minimum_tls_version == "1.2" && azurerm_windows_web_app.this[0].site_config[0].ftps_state == "Disabled"
    error_message = "The Windows app should get the same transport defaults."
  }

  assert {
    condition     = azurerm_windows_web_app.this[0].site_config[0].application_stack[0].current_stack == "dotnet"
    error_message = "current_stack should follow the chosen runtime."
  }

  assert {
    condition     = azurerm_windows_web_app.this[0].site_config[0].ip_restriction_default_action == "Deny" && azurerm_windows_web_app.this[0].site_config[0].ip_restriction[0].service_tag == "AzureFrontDoor.Backend"
    error_message = "With an allow rule, all other traffic should be denied."
  }

  assert {
    condition     = azurerm_windows_web_app.this[0].identity[0].type == "SystemAssigned, UserAssigned"
    error_message = "Both identity kinds should be attached when identity_ids is set."
  }
}

run "rejects_unknown_os_type" {
  command = plan

  variables {
    os_type = "WindowsContainer"
  }

  expect_failures = [var.os_type]
}

run "rejects_old_tls" {
  command = plan

  variables {
    minimum_tls_version = "1.0"
  }

  expect_failures = [var.minimum_tls_version]
}

run "rejects_linux_only_runtime_on_windows" {
  command = plan

  variables {
    os_type           = "Windows"
    application_stack = { python_version = "3.12" }
  }

  expect_failures = [var.application_stack]
}

run "rejects_ambiguous_access_rule" {
  command = plan

  variables {
    ip_restrictions = {
      office = {
        priority    = 100
        ip_address  = "192.0.2.0/24"
        service_tag = "AzureFrontDoor.Backend"
      }
    }
  }

  expect_failures = [var.ip_restrictions]
}
