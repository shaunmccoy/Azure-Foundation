# Windows virtual machine

Creates one Windows virtual machine with its network interface, optional empty data disks, a
generated local administrator password stored as a Key Vault secret, and NIC metrics sent to
Log Analytics. Use `for_each` on the module for several machines.

## Example

```hcl
module "vm" {
  source = "../../modules/windows_vm"

  name                       = "example-win01"
  resource_group_name        = "example-rg"
  location                   = "centralus"
  zone                       = "1"
  subnet_id                  = module.vnet.subnet_ids["workload"]
  key_vault_id               = module.key_vault.id
  source_image_id            = var.gallery_image_id # or source_image_reference = { publisher, offer, sku }
  log_analytics_workspace_id = var.log_analytics_workspace_id
  tags                       = var.tags
}
```

## Changed from the legacy module (`azure_windows_vm`)

* One VM per module call instead of `num_vms` copies; the unused `vnet_name` input is gone.
* No `admin_password` input. The password is generated with `random_password`, written to the
  Key Vault in `key_vault_id` (secret `<name>-admin-password`) and never output. It is still in
  Terraform state. Terraform's identity needs *Key Vault Secrets Officer* and network access
  to the vault. Changing a Windows VM's password through Terraform replaces the VM, so rotate
  it in the guest and update the secret.
* The unencrypted WinRM listener is gone, and so is the per-VM network security group that
  opened RDP, WinRM and HTTP to a hard-coded address range. Attach a security group to the
  subnet or to `network_interface_id`; reach the VM through Bastion or Run Command.
* The image is a gallery image ID or a marketplace reference, not a name lookup through a
  second, hard-coded provider subscription.
* Trusted Launch, managed boot diagnostics and a `zone` input are added; size, disks,
  identities, time zone, patch mode and optional Microsoft Entra login are inputs.
