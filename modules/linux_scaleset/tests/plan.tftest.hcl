# Offline tests: no Azure credentials needed. Run with `terraform test`.
mock_provider "azurerm" {}

variables {
  name                = "example-agents"
  resource_group_name = "rg"
  location            = "centralus"
  subnet_id           = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/vnet/subnets/DevOpsAgents"
  source_image_id     = "/subscriptions/00000000-0000-0000-0000-000000000002/resourceGroups/images-rg/providers/Microsoft.Compute/galleries/examplegallery/images/agent-ubuntu"
  ssh_public_key      = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABAQDC00XEI5VCmFXFK1sAlwyqplfsAVrVlcTbfKniERa84eNUm1np1Gx0f2fKvnsIxWiATaJXUxZLxLGR9WQseZZXRe6g8c+W3PVKOq6IpFjOgKhNd+XQ6cndRI3xyiB734HTh9zgWn4RKMwL4gDLm1cTFHEZYrWqIf9bV+INnxOzpYX/B5I0awDA2ucmiucmuJpJX9YWIJwKXame0NubamY15+bvCfMY8O+h2VwO0C3kmUKP3WPgKq8Nce5UW9/8rd5dpAFnbbu0KWQt62RW6WyKDK78nwHuoKRt6gXKcqp8Uckw+XU/sanzJJcSNXWbSKjiDvslPKe9hvIi1rfOKfvx test-only" # throw-away key; the private half was never kept
}

run "devops_agent_pool_defaults" {
  command = plan

  assert {
    condition     = azurerm_linux_virtual_machine_scale_set.this.upgrade_mode == "Manual" && !azurerm_linux_virtual_machine_scale_set.this.overprovision && !azurerm_linux_virtual_machine_scale_set.this.single_placement_group
    error_message = "Defaults must suit an Azure DevOps scale-set agent pool."
  }

  assert {
    condition     = azurerm_linux_virtual_machine_scale_set.this.disable_password_authentication && azurerm_linux_virtual_machine_scale_set.this.admin_password == null
    error_message = "Login must be by SSH key only."
  }

  assert {
    condition     = azurerm_linux_virtual_machine_scale_set.this.secure_boot_enabled && azurerm_linux_virtual_machine_scale_set.this.vtpm_enabled
    error_message = "Trusted Launch must be on."
  }

  assert {
    condition     = azurerm_linux_virtual_machine_scale_set.this.instances == 0 && toset(azurerm_linux_virtual_machine_scale_set.this.zones) == toset(["1", "2", "3"])
    error_message = "The pool should start empty and span three zones."
  }

  assert {
    condition     = azurerm_linux_virtual_machine_scale_set.this.os_disk[0].caching == "ReadOnly" && azurerm_linux_virtual_machine_scale_set.this.os_disk[0].storage_account_type == "StandardSSD_LRS" && length(azurerm_linux_virtual_machine_scale_set.this.os_disk[0].diff_disk_settings) == 0
    error_message = "The OS disk defaults must stay a managed StandardSSD disk with read-only caching."
  }

  assert {
    condition     = length(azurerm_linux_virtual_machine_scale_set.this.identity) == 0 && length(azurerm_linux_virtual_machine_scale_set.this.source_image_reference) == 0
    error_message = "No identity or marketplace reference is expected by default."
  }
}

run "marketplace_image_ephemeral_disk_behind_load_balancer" {
  command = plan

  variables {
    source_image_id                  = null
    source_image_reference           = { publisher = "Canonical", offer = "ubuntu-24_04-lts", sku = "server" }
    instances                        = 2
    upgrade_mode                     = "Automatic"
    zone_balance                     = true
    computer_name_prefix             = "agent"
    system_assigned_identity_enabled = true
    identity_ids                     = ["/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.ManagedIdentity/userAssignedIdentities/example-identity"]
    os_disk                          = { storage_account_type = "Standard_LRS", ephemeral = true }

    load_balancer_backend_address_pool_ids = ["/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Network/loadBalancers/example-lb/backendAddressPools/app"]
  }

  assert {
    condition     = azurerm_linux_virtual_machine_scale_set.this.source_image_reference[0].version == "latest" && azurerm_linux_virtual_machine_scale_set.this.source_image_id == null
    error_message = "The marketplace reference should be used, defaulting to the latest version."
  }

  assert {
    condition     = azurerm_linux_virtual_machine_scale_set.this.os_disk[0].diff_disk_settings[0].option == "Local" && azurerm_linux_virtual_machine_scale_set.this.os_disk[0].diff_disk_settings[0].placement == "CacheDisk"
    error_message = "The OS disk should be ephemeral, on the cache disk."
  }

  assert {
    condition     = azurerm_linux_virtual_machine_scale_set.this.identity[0].type == "SystemAssigned, UserAssigned"
    error_message = "Both identity kinds should be attached."
  }

  assert {
    condition     = length(azurerm_linux_virtual_machine_scale_set.this.network_interface[0].ip_configuration[0].load_balancer_backend_address_pool_ids) == 1
    error_message = "Instances should join the load balancer pool."
  }

  assert {
    condition     = azurerm_linux_virtual_machine_scale_set.this.upgrade_mode == "Automatic" && azurerm_linux_virtual_machine_scale_set.this.zone_balance && azurerm_linux_virtual_machine_scale_set.this.computer_name_prefix == "agent"
    error_message = "Upgrade mode, zone balance and host name prefix should be passed through."
  }
}

run "rejects_two_image_sources" {
  command = plan

  variables {
    source_image_reference = { publisher = "Canonical", offer = "ubuntu-24_04-lts", sku = "server" }
  }

  expect_failures = [var.source_image_id]
}

run "rejects_ephemeral_disk_on_ssd_storage" {
  command = plan

  variables {
    os_disk = { ephemeral = true }
  }

  expect_failures = [var.os_disk]
}

run "rejects_rolling_upgrade_mode" {
  command = plan

  variables {
    upgrade_mode = "Rolling"
  }

  expect_failures = [var.upgrade_mode]
}
