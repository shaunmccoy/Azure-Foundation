# Offline tests: no Azure credentials needed. Run with `terraform test`.
mock_provider "azurerm" {
  mock_resource "azurerm_network_interface" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Network/networkInterfaces/example-vm-NIC"
    }
  }

  mock_resource "azurerm_linux_virtual_machine" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Compute/virtualMachines/example-vm"
    }
  }

  mock_resource "azurerm_managed_disk" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Compute/disks/example-vm-DataDisk-data"
    }
  }
}

variables {
  name                       = "example-vm"
  resource_group_name        = "rg"
  location                   = "centralus"
  subnet_id                  = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/vnet/subnets/workload"
  admin_ssh_public_key       = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABAQDC00XEI5VCmFXFK1sAlwyqplfsAVrVlcTbfKniERa84eNUm1np1Gx0f2fKvnsIxWiATaJXUxZLxLGR9WQseZZXRe6g8c+W3PVKOq6IpFjOgKhNd+XQ6cndRI3xyiB734HTh9zgWn4RKMwL4gDLm1cTFHEZYrWqIf9bV+INnxOzpYX/B5I0awDA2ucmiucmuJpJX9YWIJwKXame0NubamY15+bvCfMY8O+h2VwO0C3kmUKP3WPgKq8Nce5UW9/8rd5dpAFnbbu0KWQt62RW6WyKDK78nwHuoKRt6gXKcqp8Uckw+XU/sanzJJcSNXWbSKjiDvslPKe9hvIi1rfOKfvx test-only" # throw-away key; the private half was never kept
  log_analytics_workspace_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.OperationalInsights/workspaces/logs"

  source_image_reference = {
    publisher = "Canonical"
    offer     = "ubuntu-24_04-lts"
    sku       = "server"
  }
}

run "marketplace_image_defaults" {
  command = plan

  assert {
    condition     = azurerm_linux_virtual_machine.this.disable_password_authentication && azurerm_linux_virtual_machine.this.admin_password == null
    error_message = "Login must be by SSH key only."
  }

  assert {
    condition     = azurerm_linux_virtual_machine.this.secure_boot_enabled && azurerm_linux_virtual_machine.this.vtpm_enabled
    error_message = "Trusted Launch should be on by default."
  }

  assert {
    condition     = length(azurerm_linux_virtual_machine.this.boot_diagnostics) == 1 && azurerm_linux_virtual_machine.this.boot_diagnostics[0].storage_account_uri == null
    error_message = "Boot diagnostics should use managed storage."
  }

  assert {
    condition     = azurerm_linux_virtual_machine.this.source_image_reference[0].version == "latest" && azurerm_linux_virtual_machine.this.source_image_id == null
    error_message = "The marketplace reference should be used, defaulting to the latest version."
  }

  assert {
    condition     = length(azurerm_linux_virtual_machine.this.identity) == 0 && length(azurerm_virtual_machine_extension.entra_login) == 0 && length(azurerm_managed_disk.data) == 0
    error_message = "No identity, extension or data disk is expected by default."
  }

  assert {
    condition     = azurerm_network_interface.this.ip_configuration[0].private_ip_address_allocation == "Dynamic"
    error_message = "The private IP should be dynamic unless one is given."
  }
}

run "gallery_image_zonal_with_data_disks" {
  command = plan

  variables {
    source_image_reference = null
    source_image_id        = "/subscriptions/00000000-0000-0000-0000-000000000002/resourceGroups/images-rg/providers/Microsoft.Compute/galleries/examplegallery/images/golden-ubuntu"
    zone                   = "2"
    private_ip_address     = "10.0.1.10"

    plan = {
      name      = "example-plan"
      product   = "example-product"
      publisher = "example-publisher"
    }

    data_disks = {
      data = { lun = 0, disk_size_gb = 64 }
      logs = { lun = 1, disk_size_gb = 32, storage_account_type = "Premium_LRS", caching = "None" }
    }
  }

  assert {
    condition     = azurerm_linux_virtual_machine.this.zone == "2" && alltrue([for disk in azurerm_managed_disk.data : disk.zone == "2"])
    error_message = "Data disks must follow the VM into its zone."
  }

  assert {
    condition     = length(azurerm_linux_virtual_machine.this.source_image_reference) == 0 && azurerm_linux_virtual_machine.this.plan[0].name == "example-plan"
    error_message = "The gallery image and its plan should be used."
  }

  assert {
    condition     = alltrue([for disk in azurerm_managed_disk.data : disk.network_access_policy == "DenyAll" && !disk.public_network_access_enabled])
    error_message = "Data disks must not allow export over the network."
  }

  assert {
    condition     = azurerm_managed_disk.data["logs"].name == "example-vm-DataDisk-logs" && azurerm_virtual_machine_data_disk_attachment.data["logs"].lun == 1
    error_message = "Each data disk should be named after its key and attached at its lun."
  }

  assert {
    condition     = azurerm_network_interface.this.ip_configuration[0].private_ip_address_allocation == "Static"
    error_message = "A given private IP must be allocated statically."
  }
}

run "entra_login_and_identities" {
  command = plan

  variables {
    entra_login_enabled = true
    identity_ids        = ["/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.ManagedIdentity/userAssignedIdentities/example-identity"]
  }

  assert {
    condition     = azurerm_linux_virtual_machine.this.identity[0].type == "SystemAssigned, UserAssigned"
    error_message = "Entra login needs the system-assigned identity alongside any user-assigned ones."
  }

  assert {
    condition     = azurerm_virtual_machine_extension.entra_login[0].type == "AADSSHLoginForLinux"
    error_message = "The Entra SSH login extension should be installed."
  }
}

run "generation_1_image" {
  command = plan

  variables {
    trusted_launch_enabled = false
  }

  assert {
    condition     = !azurerm_linux_virtual_machine.this.secure_boot_enabled && !azurerm_linux_virtual_machine.this.vtpm_enabled
    error_message = "Trusted Launch must be fully off for Generation 1 images."
  }
}

run "rejects_two_image_sources" {
  command = plan

  variables {
    source_image_id = "/subscriptions/00000000-0000-0000-0000-000000000002/resourceGroups/images-rg/providers/Microsoft.Compute/galleries/examplegallery/images/golden-ubuntu"
  }

  expect_failures = [var.source_image_id]
}

run "rejects_no_image_source" {
  command = plan

  variables {
    source_image_reference = null
  }

  expect_failures = [var.source_image_id]
}

run "rejects_unknown_zone" {
  command = plan

  variables {
    zone = "4"
  }

  expect_failures = [var.zone]
}

run "rejects_duplicate_luns" {
  command = plan

  variables {
    data_disks = {
      data = { lun = 0, disk_size_gb = 64 }
      logs = { lun = 0, disk_size_gb = 32 }
    }
  }

  expect_failures = [var.data_disks]
}
