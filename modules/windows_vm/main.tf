locals {
  identity_type = join(", ", compact([
    var.system_assigned_identity_enabled || var.entra_login_enabled ? "SystemAssigned" : "",
    length(var.identity_ids) > 0 ? "UserAssigned" : "",
  ]))

  # Key Vault secret names allow only letters, digits and hyphens.
  admin_password_secret_name = coalesce(var.admin_password_secret_name, "${replace(var.name, "/[^0-9A-Za-z-]/", "-")}-admin-password")
}

# Windows needs a local administrator password. It is generated here and handed straight to
# Key Vault, so no person or pipeline variable ever holds it. It is still in Terraform state:
# keep the state backend private and encrypted.
resource "random_password" "admin" {
  length           = 32
  min_lower        = 2
  min_upper        = 2
  min_numeric      = 2
  min_special      = 2
  override_special = "!#*()-_=+[]{}:?"
}

resource "azurerm_key_vault_secret" "admin_password" {
  name            = local.admin_password_secret_name
  key_vault_id    = var.key_vault_id
  value           = random_password.admin.result
  content_type    = "password"
  expiration_date = var.admin_password_secret_expiration_date
  tags            = var.tags
}

resource "azurerm_network_interface" "this" {
  name                           = "${var.name}-NIC"
  location                       = var.location
  resource_group_name            = var.resource_group_name
  accelerated_networking_enabled = var.accelerated_networking_enabled
  tags                           = var.tags

  ip_configuration {
    name                          = "internal"
    subnet_id                     = var.subnet_id
    private_ip_address_allocation = var.private_ip_address == null ? "Dynamic" : "Static"
    private_ip_address            = var.private_ip_address
  }
}

# No winrm_listener block: the legacy module opened an unencrypted WinRM listener.
resource "azurerm_windows_virtual_machine" "this" {
  name                  = var.name
  computer_name         = var.computer_name
  location              = var.location
  resource_group_name   = var.resource_group_name
  network_interface_ids = [azurerm_network_interface.this.id]
  size                  = var.size
  zone                  = var.zone
  source_image_id       = var.source_image_id
  timezone              = var.timezone
  license_type          = var.license_type
  tags                  = var.tags

  admin_username = var.admin_username
  admin_password = random_password.admin.result

  secure_boot_enabled        = var.trusted_launch_enabled
  vtpm_enabled               = var.trusted_launch_enabled
  encryption_at_host_enabled = var.encryption_at_host_enabled
  patch_mode                 = var.patch_mode
  patch_assessment_mode      = var.patch_assessment_mode
  automatic_updates_enabled  = var.patch_mode != "Manual"

  os_disk {
    name                   = "${var.name}-OSDisk"
    caching                = var.os_disk.caching
    storage_account_type   = var.os_disk.storage_account_type
    disk_size_gb           = var.os_disk.disk_size_gb
    disk_encryption_set_id = var.os_disk.disk_encryption_set_id
  }

  dynamic "source_image_reference" {
    for_each = var.source_image_reference == null ? [] : [var.source_image_reference]

    content {
      publisher = source_image_reference.value.publisher
      offer     = source_image_reference.value.offer
      sku       = source_image_reference.value.sku
      version   = source_image_reference.value.version
    }
  }

  dynamic "plan" {
    for_each = var.plan == null ? [] : [var.plan]

    content {
      name      = plan.value.name
      product   = plan.value.product
      publisher = plan.value.publisher
    }
  }

  # Managed boot diagnostics: no storage account or access key needed.
  boot_diagnostics {}

  dynamic "identity" {
    for_each = local.identity_type == "" ? [] : [1]

    content {
      type         = local.identity_type
      identity_ids = length(var.identity_ids) > 0 ? var.identity_ids : null
    }
  }
}

resource "azurerm_managed_disk" "data" {
  for_each = var.data_disks

  name                   = "${var.name}-DataDisk-${each.key}"
  location               = var.location
  resource_group_name    = var.resource_group_name
  zone                   = var.zone
  create_option          = "Empty"
  disk_size_gb           = each.value.disk_size_gb
  storage_account_type   = each.value.storage_account_type
  disk_encryption_set_id = each.value.disk_encryption_set_id
  tags                   = var.tags

  # No SAS export or import of the disk contents over the network.
  public_network_access_enabled = false
  network_access_policy         = "DenyAll"
}

resource "azurerm_virtual_machine_data_disk_attachment" "data" {
  for_each = var.data_disks

  managed_disk_id    = azurerm_managed_disk.data[each.key].id
  virtual_machine_id = azurerm_windows_virtual_machine.this.id
  lun                = each.value.lun
  caching            = each.value.caching
}

resource "azurerm_virtual_machine_extension" "entra_login" {
  count = var.entra_login_enabled ? 1 : 0

  name                       = "AADLoginForWindows"
  virtual_machine_id         = azurerm_windows_virtual_machine.this.id
  publisher                  = "Microsoft.Azure.ActiveDirectory"
  type                       = "AADLoginForWindows"
  type_handler_version       = "2.0"
  auto_upgrade_minor_version = true
  tags                       = var.tags
}

# Virtual machines expose no platform log categories; the NIC carries the network metrics.
resource "azurerm_monitor_diagnostic_setting" "network_interface" {
  name                       = "LOGANALYTICS-DIAGNOSTICS"
  target_resource_id         = azurerm_network_interface.this.id
  log_analytics_workspace_id = var.log_analytics_workspace_id

  enabled_metric {
    category = "AllMetrics"
  }
}
