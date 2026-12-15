# Azure DevOps Linux agents

Deploys self-hosted Azure Pipelines agents on Linux VMs, spread across availability zones,
behind a dedicated network security group, and registers them at first boot.

Each VM runs a cloud-init script (`debian_init.sh.tftpl` or `rhel_init.sh.tftpl`, chosen by
`linux_dialect`) that installs the Azure CLI, PowerShell, Docker and AzCopy (Debian only),
then registers and starts `agents_per_vm` agents. Output: `/var/log/cloud-init-output.log`.

## Example

```hcl
module "agents" {
  source = "../../modules/devops_agent_linux"

  num_agents                 = 2
  resource_group_name        = "example-rg"
  location                   = "centralus"
  subnet_id                  = module.vnet.subnet_ids["DevOpsAgents"]
  nsg_name                   = "example-devopsagent-nsg"
  admin_ssh_public_key       = var.admin_ssh_public_key
  devops_url                 = "https://dev.azure.com/example-org"
  devops_project_name        = "example-project"
  agent_pool_name            = "example-pool" # or agent_role = "deployment" + deployment_group_name
  agent_pat_token            = var.agent_pat_token
  log_analytics_workspace_id = var.log_analytics_workspace_id
}
```

## Changed from the legacy module (`azure_devops_agent_linux`, `provisioners/ansible`)

* No Ansible and no SSH from the machine running Terraform: the `azure_devops_agent` role is
  replaced by the first-boot script. Its deployment-group role is `agent_role = "deployment"`.
* SSH key only (`admin_ssh_public_key`); no generated password, and none is output.
* The token (`agent_pat_token`, scope *Agent Pools: Read & manage*, short-lived) reaches the VM
  in custom data and is used once. Changing it, the script or the proxy does not rebuild VMs:
  remove the agent in Azure DevOps and `terraform apply -replace=...` the VM.
* Zones, Trusted Launch, managed boot diagnostics, image, size, proxy, agent version and
  identities (user- and/or system-assigned) are inputs or defaults.
* For new pools prefer Managed DevOps Pools or `modules/linux_scaleset`: no stored token.
