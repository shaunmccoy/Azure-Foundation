# Offline tests: no Azure credentials needed. Run with `terraform test`.
mock_provider "azurerm" {
  mock_resource "azurerm_network_interface" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Network/networkInterfaces/EXAMPLE-WINAGENT-NIC01"
    }
  }

  mock_resource "azurerm_network_security_group" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Network/networkSecurityGroups/example-winagent-nsg"
    }
  }

  mock_resource "azurerm_windows_virtual_machine" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Compute/virtualMachines/EXAMPLEWINAGT01"
    }
  }
}

mock_provider "random" {}

variables {
  num_agents                 = 4
  resource_group_name        = "rg"
  location                   = "centralus"
  subnet_id                  = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/vnet/subnets/DevOpsAgents"
  nsg_name                   = "example-winagent-nsg"
  vm_name_prefix             = "EXAMPLE"
  key_vault_id               = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.KeyVault/vaults/example-kv"
  devops_url                 = "https://dev.azure.com/example-org"
  agent_pool_name            = "example-pool"
  agent_pat_token            = "not-a-real-token"
  log_analytics_workspace_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.OperationalInsights/workspaces/logs"
}

run "first_boot_setup_without_inbound_management" {
  command = plan

  assert {
    condition     = alltrue([for vm in azurerm_windows_virtual_machine.agents : length(vm.winrm_listener) == 0])
    error_message = "No WinRM listener may be configured."
  }

  assert {
    condition     = length(azurerm_network_security_rule.allow_rdp) == 0 && azurerm_network_security_rule.deny_inbound.access == "Deny" && azurerm_network_security_rule.deny_inbound.destination_port_range == "*"
    error_message = "All inbound traffic must be denied and no management port opened by default."
  }

  assert {
    condition     = [for key in ["01", "02", "03", "04"] : azurerm_windows_virtual_machine.agents[key].zone] == ["1", "2", "3", "1"]
    error_message = "Agents must be spread across the zones in turn."
  }

  assert {
    condition     = azurerm_windows_virtual_machine.agents["01"].name == "EXAMPLEWINAGT01" && azurerm_key_vault_secret.admin_password["01"].name == "EXAMPLEWINAGT01-admin-password"
    error_message = "Unexpected VM or password secret name."
  }

  assert {
    condition     = alltrue([for vm in azurerm_windows_virtual_machine.agents : vm.secure_boot_enabled && vm.vtpm_enabled])
    error_message = "Trusted Launch must be on."
  }

  assert {
    condition     = !strcontains(base64decode(local.custom_data), var.agent_pat_token) && !strcontains(base64decode(local.custom_data), base64encode(var.agent_pat_token))
    error_message = "The token must not be written to custom data."
  }

  assert {
    condition     = strcontains(base64decode(local.custom_data), "$AgentVersion = '5.283.1'") && strcontains(base64decode(local.custom_data), "$PoolName = 'example-pool'") && strcontains(base64decode(local.custom_data), "$ProxyUrl = ''")
    error_message = "The setup script must carry the agent version and pool, and no proxy by default."
  }

  assert {
    condition     = azurerm_virtual_machine_extension.install_agent["01"].type == "CustomScriptExtension" && azurerm_virtual_machine_extension.install_agent["01"].settings == null
    error_message = "The agent must be installed by the Custom Script Extension, with nothing in its public settings."
  }

  assert {
    condition     = nonsensitive(strcontains(jsondecode(azurerm_virtual_machine_extension.install_agent["01"].protected_settings).commandToExecute, "-TokenBase64 '${base64encode(var.agent_pat_token)}'"))
    error_message = "The token must be passed to the script through the extension's protected settings."
  }
}

run "gallery_image_proxy_and_rdp_from_bastion" {
  command = plan

  variables {
    num_agents                       = 1
    zones                            = []
    source_image_id                  = "/subscriptions/00000000-0000-0000-0000-000000000002/resourceGroups/images-rg/providers/Microsoft.Compute/galleries/examplegallery/images/agent-windows"
    proxy_url                        = "http://proxy.example.com:3128"
    agents_per_vm                    = 2
    agent_service_account            = "NT AUTHORITY\\SYSTEM"
    rdp_source_address_prefixes      = ["10.0.250.0/26"]
    system_assigned_identity_enabled = true
  }

  assert {
    condition     = azurerm_windows_virtual_machine.agents["01"].zone == null
    error_message = "No zone may be set when zones is empty."
  }

  assert {
    condition     = length(azurerm_windows_virtual_machine.agents["01"].source_image_reference) == 0 && azurerm_windows_virtual_machine.agents["01"].source_image_id == var.source_image_id
    error_message = "A gallery image must replace the marketplace reference."
  }

  assert {
    condition     = strcontains(base64decode(local.custom_data), "$ProxyUrl = 'http://proxy.example.com:3128'") && strcontains(base64decode(local.custom_data), "$AgentCount = 2") && strcontains(base64decode(local.custom_data), "$ServiceAccount = 'NT AUTHORITY\\SYSTEM'")
    error_message = "Proxy, agent count and service account must reach the setup script."
  }

  assert {
    condition     = azurerm_network_security_rule.allow_rdp[0].destination_port_range == "3389" && azurerm_network_security_rule.allow_rdp[0].priority < azurerm_network_security_rule.deny_inbound.priority
    error_message = "RDP should be allowed only from the listed prefixes, ahead of the catch-all deny."
  }

  assert {
    condition     = azurerm_windows_virtual_machine.agents["01"].identity[0].type == "SystemAssigned"
    error_message = "The system-assigned identity should be attached."
  }
}

run "rejects_long_name_prefix" {
  command = plan

  variables {
    vm_name_prefix = "EXAMPLE1"
  }

  expect_failures = [var.vm_name_prefix]
}

run "rejects_custom_service_account" {
  command = plan

  variables {
    agent_service_account = "EXAMPLE\\svc-build"
  }

  expect_failures = [var.agent_service_account]
}

run "rejects_plain_http_devops_url" {
  command = plan

  variables {
    devops_url = "http://dev.azure.com/example-org"
  }

  expect_failures = [var.devops_url]
}
