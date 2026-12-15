# Offline tests: no Azure credentials needed. Run with `terraform test`.
mock_provider "azurerm" {
  mock_resource "azurerm_linux_function_app" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Web/sites/example-func"
    }
  }

  mock_resource "azurerm_windows_function_app" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Web/sites/example-func"
    }
  }
}

variables {
  name                       = "example-func"
  resource_group_name        = "rg"
  location                   = "centralus"
  service_plan_id            = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Web/serverFarms/example-plan"
  storage_account_id         = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Storage/storageAccounts/examplefuncstorage01"
  log_analytics_workspace_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.OperationalInsights/workspaces/logs"
}

run "linux_defaults" {
  command = plan

  assert {
    condition     = length(azurerm_linux_function_app.this) == 1 && length(azurerm_windows_function_app.this) == 0
    error_message = "A Linux function app should be created by default."
  }

  assert {
    condition     = azurerm_linux_function_app.this[0].storage_uses_managed_identity && azurerm_linux_function_app.this[0].storage_account_name == "examplefuncstorage01" && azurerm_linux_function_app.this[0].storage_account_access_key == null
    error_message = "Host storage should use the managed identity and no access key."
  }

  assert {
    condition     = length(azurerm_role_assignment.storage) == 3 && azurerm_role_assignment.storage["Storage Blob Data Owner"].scope == var.storage_account_id
    error_message = "The app's identity should get the three data roles on the storage account."
  }

  assert {
    condition     = !azurerm_linux_function_app.this[0].builtin_logging_enabled && azurerm_linux_function_app.this[0].content_share_force_disabled
    error_message = "Features that need a storage connection string should be off."
  }

  assert {
    condition     = azurerm_linux_function_app.this[0].https_only && azurerm_linux_function_app.this[0].site_config[0].minimum_tls_version == "1.2" && azurerm_linux_function_app.this[0].site_config[0].ftps_state == "Disabled"
    error_message = "The app should be HTTPS only, TLS 1.2 minimum, with FTPS disabled."
  }

  assert {
    condition     = !azurerm_linux_function_app.this[0].ftp_publish_basic_authentication_enabled && !azurerm_linux_function_app.this[0].webdeploy_publish_basic_authentication_enabled
    error_message = "Basic-auth publishing should be disabled."
  }

  assert {
    condition     = !azurerm_linux_function_app.this[0].public_network_access_enabled && azurerm_linux_function_app.this[0].functions_extension_version == "~4"
    error_message = "Public network access should be off and the runtime should be ~4."
  }
}

run "windows_with_private_endpoint" {
  command = plan

  variables {
    os_type                          = "Windows"
    application_stack                = { dotnet_version = "v8.0", use_dotnet_isolated_runtime = true }
    storage_role_assignments_enabled = false
    virtual_network_subnet_id        = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/vnet/subnets/AppIntegration"

    private_endpoint = {
      subnet_id            = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/vnet/subnets/PrivateLink"
      private_dns_zone_ids = ["/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Network/privateDnsZones/privatelink.azurewebsites.net"]
    }
  }

  assert {
    condition     = length(azurerm_windows_function_app.this) == 1 && length(azurerm_linux_function_app.this) == 0
    error_message = "os_type = Windows should create a Windows function app only."
  }

  assert {
    condition     = azurerm_windows_function_app.this[0].storage_uses_managed_identity && azurerm_windows_function_app.this[0].storage_account_access_key == null && azurerm_windows_function_app.this[0].https_only
    error_message = "The Windows app should also use identity-based storage and HTTPS only."
  }

  assert {
    condition     = length(azurerm_role_assignment.storage) == 0
    error_message = "No role assignments when storage_role_assignments_enabled is false."
  }

  assert {
    condition     = length(azurerm_private_endpoint.this) == 1 && azurerm_private_endpoint.this[0].private_service_connection[0].subresource_names[0] == "sites"
    error_message = "A private endpoint for the sites sub-resource should be created."
  }
}

run "rejects_python_on_windows" {
  command = plan

  variables {
    os_type           = "Windows"
    application_stack = { python_version = "3.12" }
  }

  expect_failures = [var.application_stack]
}

run "rejects_old_tls" {
  command = plan

  variables {
    minimum_tls_version = "1.1"
  }

  expect_failures = [var.minimum_tls_version]
}

run "rejects_unknown_os_type" {
  command = plan

  variables {
    os_type = "WindowsContainer"
  }

  expect_failures = [var.os_type]
}
