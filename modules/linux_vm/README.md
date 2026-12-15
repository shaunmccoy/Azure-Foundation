# Linux virtual machine

Creates one Linux virtual machine with its network interface, optional empty data disks and
NIC metrics sent to Log Analytics. Use `for_each` on the module for several machines, giving
each its own `zone`.

## Example

```hcl
module "vm" {
  source = "../../modules/linux_vm"

  name                       = "example-vm"
  resource_group_name        = "example-rg"
  location                   = "centralus"
  zone                       = "1"
  subnet_id                  = module.vnet.subnet_ids["workload"]
  admin_ssh_public_key       = var.admin_ssh_public_key
  source_image_id            = var.gallery_image_id # or source_image_reference = { publisher, offer, sku }
  data_disks                 = { data = { lun = 0, disk_size_gb = 64 } }
  log_analytics_workspace_id = var.log_analytics_workspace_id
  tags                       = var.tags
}
```

## Changed from the legacy module (`linux_vm`)

* One VM per module call instead of `num_agents` copies; the unused `vnet_name` input is gone.
* SSH key only. The admin password, password SSH login and reading `~/.ssh/id_rsa.pub` from
  the machine running Terraform are gone; pass the public key in `admin_ssh_public_key`.
* The image is passed as a gallery image ID (`source_image_id`) or a marketplace reference,
  not looked up by name through a second, hard-coded provider subscription. The marketplace
  `plan` is an input instead of a fixed CIS Ubuntu 18.04 plan.
* Trusted Launch is on by default (needs a Generation 2 image; `trusted_launch_enabled = false`
  for older images). Boot diagnostics use managed storage. `zone` pins the VM and its disks.
* Size, OS disk, data disks, managed identities, patch mode and host encryption are inputs.
  Data disks refuse network export.
* Optional Microsoft Entra SSH login (`entra_login_enabled`); grant people the *Virtual Machine
  Administrator Login* or *Virtual Machine User Login* role on the VM.
* No network security group is created; attach one to the subnet, or to `network_interface_id`.
