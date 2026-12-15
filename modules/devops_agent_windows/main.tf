# Self-hosted Azure Pipelines agents on Windows VMs, registered with a PAT at first boot.
#
# Nothing connects to the VMs to configure them: the setup script travels as custom data and
# the Custom Script Extension runs it once. No WinRM listener, no inbound port, no Ansible.
# For new pools prefer Managed DevOps Pools, which need no long-lived PAT at all.

locals {
  agents = { for i in range(var.num_agents) : format("%02d", i + 1) => i }

  vm_names = { for key, i in local.agents : key => "${var.vm_name_prefix}WINAGT${key}" }

  identity_type = join(", ", compact([
    var.system_assigned_identity_enabled ? "SystemAssigned" : "",
    length(var.managed_identity_ids) > 0 ? "UserAssigned" : "",
  ]))

  # The script holds no secret. Values are embedded in single-quoted PowerShell strings.
  custom_data = base64encode(templatefile("${path.module}/install-agent.ps1.tftpl", {
    agent_version   = replace(var.agent_version, "'", "''")
    nbr_agents      = var.agents_per_vm
    devops_url      = replace(var.devops_url, "'", "''")
    agent_pool_name = replace(var.agent_pool_name, "'", "''")
    service_account = var.agent_service_account
    proxy_url       = var.proxy_url == null ? "" : replace(var.proxy_url, "'", "''")
  }))

  # Windows writes custom data to C:\AzureData\CustomData.bin. The token is base64-encoded
  # only so that it cannot break the quoting of the command line.
  install_command = join(" ", [
    "powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -Command",
    "\"Copy-Item -Path 'C:\\AzureData\\CustomData.bin' -Destination 'C:\\AzureData\\install-agent.ps1' -Force;",
    "& 'C:\\AzureData\\install-agent.ps1' -TokenBase64 '${base64encode(var.agent_pat_token)}';",
    "exit $LASTEXITCODE\"",
  ])
}

module "network_security_group" {
  source = "../network_security_group"

  name                       = var.nsg_name
  resource_group_name        = var.resource_group_name
  location                   = var.location
  log_analytics_workspace_id = var.log_analytics_workspace_id
  tags                       = var.tags

  # The baseline rules open SSH and RDP to the whole virtual network; agents need neither.
  default_rules_enabled = false
}

resource "azurerm_network_security_rule" "allow_rdp" {
  count = length(var.rdp_source_address_prefixes) == 0 ? 0 : 1

  name                        = "Allow-RDP-Inbound"
  description                 = "Managed by Terraform - Allow RDP from the listed management prefixes"
  priority                    = 1000
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  destination_port_range      = "3389"
  source_address_prefixes     = var.rdp_source_address_prefixes
  destination_address_prefix  = "VirtualNetwork"
  resource_group_name         = var.resource_group_name
  network_security_group_name = module.network_security_group.name
}

resource "azurerm_network_security_rule" "deny_inbound" {
  name                        = "Deny-Incoming-CatchAll"
  description                 = "Managed by Terraform - Deny all other inbound traffic"
  priority                    = 4096
  direction                   = "Inbound"
  access                      = "Deny"
  protocol                    = "*"
  source_port_range           = "*"
  destination_port_range      = "*"
  source_address_prefix       = "*"
  destination_address_prefix  = "*"
  resource_group_name         = var.resource_group_name
  network_security_group_name = module.network_security_group.name
}

resource "azurerm_network_interface" "agents" {
  for_each = local.agents

  name                = "${var.vm_name_prefix}-WINAGENT-NIC${each.key}"
  location            = var.location
  resource_group_name = var.resource_group_name
  tags                = var.tags

  ip_configuration {
    name                          = "${var.vm_name_prefix}-WINAGENT-IP${each.key}"
    subnet_id                     = var.subnet_id
    private_ip_address_allocation = "Dynamic"
  }
}

resource "azurerm_monitor_diagnostic_setting" "network_interface" {
  for_each = local.agents

  name                       = "LOGANALYTICS-DIAGNOSTICS"
  target_resource_id         = azurerm_network_interface.agents[each.key].id
  log_analytics_workspace_id = var.log_analytics_workspace_id

  enabled_metric {
    category = "AllMetrics"
  }
}

resource "azurerm_network_interface_security_group_association" "agents" {
  for_each = local.agents

  network_interface_id      = azurerm_network_interface.agents[each.key].id
  network_security_group_id = module.network_security_group.id
}

# Windows needs a local administrator password. Each VM gets its own, generated here and
# handed straight to Key Vault. It is still in Terraform state: keep the backend private.
resource "random_password" "admin" {
  for_each = local.agents

  length           = 32
  min_lower        = 2
  min_upper        = 2
  min_numeric      = 2
  min_special      = 2
  override_special = "!#*()-_=+[]{}:?"
}

resource "azurerm_key_vault_secret" "admin_password" {
  for_each = local.agents

  name         = "${local.vm_names[each.key]}-admin-password"
  key_vault_id = var.key_vault_id
  value        = random_password.admin[each.key].result
  content_type = "password"
  tags         = var.tags
}

# No winrm_listener block: the legacy module opened an unencrypted WinRM listener.
resource "azurerm_windows_virtual_machine" "agents" {
  for_each = local.agents

  name                  = local.vm_names[each.key]
  location              = var.location
  resource_group_name   = var.resource_group_name
  network_interface_ids = [azurerm_network_interface.agents[each.key].id]
  size                  = var.agent_vm_size
  zone                  = length(var.zones) == 0 ? null : var.zones[each.value % length(var.zones)]
  custom_data           = local.custom_data
  source_image_id       = var.source_image_id
  timezone              = var.timezone
  tags                  = var.tags

  admin_username      = var.admin_username
  admin_password      = random_password.admin[each.key].result
  secure_boot_enabled = true
  vtpm_enabled        = true

  os_disk {
    name                 = "${local.vm_names[each.key]}-OSDisk"
    caching              = "ReadWrite"
    storage_account_type = "StandardSSD_LRS"
    disk_size_gb         = var.os_disk_size_gb
  }

  dynamic "source_image_reference" {
    for_each = var.source_image_id == null ? [var.windows_image] : []

    content {
      publisher = source_image_reference.value.publisher
      offer     = source_image_reference.value.offer
      sku       = source_image_reference.value.sku
      version   = source_image_reference.value.version
    }
  }

  # Managed boot diagnostics: no storage account or access key needed.
  boot_diagnostics {}

  dynamic "identity" {
    for_each = local.identity_type == "" ? [] : [1]

    content {
      type         = local.identity_type
      identity_ids = length(var.managed_identity_ids) > 0 ? var.managed_identity_ids : null
    }
  }

  lifecycle {
    # Custom data is only read at first boot. Editing the setup script, the agent version
    # or the proxy should not destroy registered agents; replace a VM to rebuild it.
    ignore_changes = [custom_data]
  }
}

resource "azurerm_virtual_machine_extension" "install_agent" {
  for_each = local.agents

  name                       = "install-devops-agent"
  virtual_machine_id         = azurerm_windows_virtual_machine.agents[each.key].id
  publisher                  = "Microsoft.Compute"
  type                       = "CustomScriptExtension"
  type_handler_version       = "1.10"
  auto_upgrade_minor_version = true
  tags                       = var.tags

  # Protected settings are encrypted for the VM and kept out of the extension's logs.
  protected_settings = jsonencode({
    commandToExecute = local.install_command
  })

  lifecycle {
    # The token only matters at first boot; rotating it must not re-run the extension.
    ignore_changes = [protected_settings]
  }
}
