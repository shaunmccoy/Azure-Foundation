# Offline tests: no Azure credentials needed. Run with `terraform test`.
mock_provider "azurerm" {
  mock_resource "azurerm_network_interface" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Network/networkInterfaces/example-win01-NIC"
    }
  }

  mock_resource "azurerm_windows_virtual_machine" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Compute/virtualMachines/example-win01"
    }
  }

  mock_resource "azurerm_managed_disk" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Compute/disks/example-win01-DataDisk-data"
    }
  }
}

mock_provider "random" {}

variables {
  name                       = "example-win01"
  resource_group_name        = "rg"
  location                   = "centralus"
  subnet_id                  = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/vnet/subnets/workload"
  key_vault_id               = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.KeyVault/vaults/example-kv"
  log_analytics_workspace_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.OperationalInsights/workspaces/logs"

  source_image_reference = {
    publisher = "MicrosoftWindowsServer"
    offer     = "WindowsServer"
    sku       = "2025-datacenter-azure-edition"
  }
}

run "marketplace_image_defaults" {
  command = plan

  assert {
    condition     = azurerm_key_vault_secret.admin_password.name == "example-win01-admin-password" && azurerm_key_vault_secret.admin_password.key_vault_id == var.key_vault_id
    error_message = "The generated password must be stored in the caller's Key Vault under the default name."
  }

  assert {
    condition     = random_password.admin.length >= 24 && random_password.admin.min_special > 0 && random_password.admin.min_numeric > 0
    error_message = "The administrator password should be long and complex."
  }

  assert {
    condition     = length(azurerm_windows_virtual_machine.this.winrm_listener) == 0
    error_message = "No WinRM listener may be configured."
  }

  assert {
    condition     = azurerm_windows_virtual_machine.this.secure_boot_enabled && azurerm_windows_virtual_machine.this.vtpm_enabled
    error_message = "Trusted Launch should be on by default."
  }

  assert {
    condition     = length(azurerm_windows_virtual_machine.this.boot_diagnostics) == 1 && azurerm_windows_virtual_machine.this.boot_diagnostics[0].storage_account_uri == null
    error_message = "Boot diagnostics should use managed storage."
  }

  assert {
    condition     = azurerm_windows_virtual_machine.this.patch_mode == "AutomaticByOS" && azurerm_windows_virtual_machine.this.automatic_updates_enabled
    error_message = "Windows Update should patch the guest by default."
  }

  assert {
    condition     = length(azurerm_windows_virtual_machine.this.identity) == 0 && length(azurerm_virtual_machine_extension.entra_login) == 0 && length(azurerm_managed_disk.data) == 0
    error_message = "No identity, extension or data disk is expected by default."
  }
}

run "gallery_image_zonal_with_data_disk" {
  command = plan

  variables {
    name                   = "example_windows_server"
    computer_name          = "examplewin01"
    source_image_reference = null
    source_image_id        = "/subscriptions/00000000-0000-0000-0000-000000000002/resourceGroups/images-rg/providers/Microsoft.Compute/galleries/examplegallery/images/golden-windows"
    zone                   = "3"
    timezone               = "W. Europe Standard Time"
    patch_mode             = "Manual"
    data_disks             = { data = { lun = 0, disk_size_gb = 128 } }
  }

  assert {
    condition     = azurerm_windows_virtual_machine.this.computer_name == "examplewin01" && azurerm_key_vault_secret.admin_password.name == "example-windows-server-admin-password"
    error_message = "A long VM name needs a separate host name, and the secret name may only hold letters, digits and hyphens."
  }

  assert {
    condition     = azurerm_windows_virtual_machine.this.zone == "3" && azurerm_managed_disk.data["data"].zone == "3"
    error_message = "Data disks must follow the VM into its zone."
  }

  assert {
    condition     = azurerm_managed_disk.data["data"].network_access_policy == "DenyAll" && !azurerm_managed_disk.data["data"].public_network_access_enabled
    error_message = "Data disks must not allow export over the network."
  }

  assert {
    condition     = !azurerm_windows_virtual_machine.this.automatic_updates_enabled
    error_message = "Manual patching requires automatic updates to be off."
  }
}

run "entra_login" {
  command = plan

  variables {
    entra_login_enabled        = true
    admin_password_secret_name = "custom-secret-name"
  }

  assert {
    condition     = azurerm_windows_virtual_machine.this.identity[0].type == "SystemAssigned" && azurerm_virtual_machine_extension.entra_login[0].type == "AADLoginForWindows"
    error_message = "Entra login needs the system-assigned identity and the login extension."
  }

  assert {
    condition     = azurerm_key_vault_secret.admin_password.name == "custom-secret-name"
    error_message = "The secret name override should be used."
  }
}

run "rejects_long_host_name" {
  command = plan

  variables {
    name = "example-windows-server-01"
  }

  expect_failures = [var.computer_name]
}

run "rejects_two_image_sources" {
  command = plan

  variables {
    source_image_id = "/subscriptions/00000000-0000-0000-0000-000000000002/resourceGroups/images-rg/providers/Microsoft.Compute/galleries/examplegallery/images/golden-windows"
  }

  expect_failures = [var.source_image_id]
}

run "rejects_unknown_patch_mode" {
  command = plan

  variables {
    patch_mode = "ImageDefault"
  }

  expect_failures = [var.patch_mode]
}
