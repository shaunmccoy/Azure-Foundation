# Linux scale set

Creates a Linux virtual machine scale set with SSH-key login, Trusted Launch and managed boot
diagnostics. The defaults suit an Azure DevOps scale-set agent pool: no instances to start
with, manual upgrades, no overprovisioning, and capacity changes made by Azure DevOps ignored.

## Example

```hcl
module "agents" {
  source = "../../modules/linux_scaleset"

  name                = "example-agents"
  resource_group_name = "example-rg"
  location            = "centralus"
  subnet_id           = module.vnet.subnet_ids["DevOpsAgents"]
  source_image_id     = var.gallery_image_id # or source_image_reference = { publisher, offer, sku }
  ssh_public_key      = var.ssh_public_key
  identity_ids        = [module.devops_identity.id]
  tags                = var.tags
}
```

## Changed from the legacy modules (`azure_scaleset`, `azure_devops_agents`)

* One module replaces both; `azure_devops_agents` used `azurerm_virtual_machine_scale_set`,
  which no longer exists. Its marketplace image is covered by `source_image_reference`.
* Carried over from `azure_scaleset` as inputs: `upgrade_mode`, `overprovision`,
  `zone_balance`, `computer_name_prefix`, `os_disk` (size, type, caching, ephemeral),
  `load_balancer_backend_address_pool_ids` and a system-assigned identity.
* Not carried over: the random name suffix with create-before-destroy (the name is exactly
  `name`), the resource group lookup, and the M-series-only write accelerator switch.
* The OS disk is a managed StandardSSD disk unless `os_disk.ephemeral = true`; the legacy
  default was an ephemeral Standard_LRS disk. The default zones are 1, 2 and 3, not 1 and 2.
* Trusted Launch is always on, so images must be Generation 2. No password login, no
  storage account for boot diagnostics, and the marketplace `plan` is optional.
* Neither legacy module had autoscale rules or data disks, so none were added: Azure DevOps
  sets the capacity of an agent pool itself.
