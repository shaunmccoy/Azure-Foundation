# Scale set shaped for Azure DevOps "scale set agent" pools: by default manual upgrade
# mode and no overprovisioning; single placement group off, capacity changes ignored.
locals {
  identity_type = join(", ", compact([
    var.system_assigned_identity_enabled ? "SystemAssigned" : "",
    length(var.identity_ids) > 0 ? "UserAssigned" : "",
  ]))
}

resource "azurerm_linux_virtual_machine_scale_set" "this" {
  name                = var.name
  resource_group_name = var.resource_group_name
  location            = var.location
  sku                 = var.sku
  instances           = var.instances
  zones               = var.zones
  zone_balance        = var.zone_balance
  tags                = var.tags

  admin_username                  = var.admin_username
  computer_name_prefix            = var.computer_name_prefix
  disable_password_authentication = true
  custom_data                     = var.custom_data
  source_image_id                 = var.source_image_id

  upgrade_mode           = var.upgrade_mode
  overprovision          = var.overprovision
  single_placement_group = false
  secure_boot_enabled    = true
  vtpm_enabled           = true

  admin_ssh_key {
    username   = var.admin_username
    public_key = var.ssh_public_key
  }

  os_disk {
    caching              = var.os_disk.caching
    storage_account_type = var.os_disk.storage_account_type
    disk_size_gb         = var.os_disk.disk_size_gb

    dynamic "diff_disk_settings" {
      for_each = var.os_disk.ephemeral ? [1] : []

      content {
        option    = "Local"
        placement = var.os_disk.ephemeral_placement
      }
    }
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

  network_interface {
    name    = "${var.name}-NIC"
    primary = true

    ip_configuration {
      name      = "internal"
      primary   = true
      subnet_id = var.subnet_id

      load_balancer_backend_address_pool_ids = var.load_balancer_backend_address_pool_ids
    }
  }

  # Managed boot diagnostics: no storage account or access key needed.
  boot_diagnostics {}

  dynamic "plan" {
    for_each = var.plan == null ? [] : [var.plan]

    content {
      name      = plan.value.name
      product   = plan.value.product
      publisher = plan.value.publisher
    }
  }

  dynamic "identity" {
    for_each = local.identity_type == "" ? [] : [1]

    content {
      type         = local.identity_type
      identity_ids = length(var.identity_ids) > 0 ? var.identity_ids : null
    }
  }

  lifecycle {
    # Azure DevOps scales the pool and tags instances it owns.
    ignore_changes = [instances, tags["__AzureDevOpsElasticPool"], tags["__AzureDevOpsElasticPoolTimeStamp"]]
  }
}
