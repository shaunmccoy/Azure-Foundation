# Azure DevOps Windows agents

Deploys self-hosted Azure Pipelines agents on Windows VMs, spread across availability zones,
behind a network security group that denies all inbound traffic, and registers them at first
boot with the Custom Script Extension.

The setup script (`install-agent.ps1.tftpl`) travels as VM custom data and holds no secret;
the extension runs it once and passes the token from its encrypted protected settings. Output
is under `C:\WindowsAzure\Logs\Plugins\Microsoft.Compute.CustomScriptExtension\` on the VM.

## Example

```hcl
module "windows_agents" {
  source = "../../modules/devops_agent_windows"

  num_agents                 = 2
  resource_group_name        = "example-rg"
  location                   = "centralus"
  subnet_id                  = module.vnet.subnet_ids["DevOpsAgents"]
  nsg_name                   = "example-winagent-nsg"
  key_vault_id               = module.key_vault.id
  devops_url                 = "https://dev.azure.com/example-org"
  agent_pool_name            = "example-pool"
  agent_pat_token            = var.agent_pat_token
  log_analytics_workspace_id = var.log_analytics_workspace_id
}
```

## Changed from the legacy modules (`windows_devops_agent_Winrm`, `provisioners/ansible-windowsAgent*`)

* No WinRM (the legacy listener was unencrypted HTTP with Basic auth), no `az vm run-command`
  from the runner and no local Ansible: the agent installs itself at first boot. The playbook
  was not in the legacy sources, so the script installs and registers the agent only; bake
  build tools into the image (`source_image_id`).
* No inbound rule for RDP, WinRM or HTTP. `rdp_source_address_prefixes` can admit Bastion.
* The admin password is generated per VM and stored in `key_vault_id`; it is no longer read
  from a hard-coded vault in another subscription. `agent_pat_token` is a required sensitive
  input (scope *Agent Pools: Read & manage*, short-lived); rotating it does not touch VMs.
* Image, size, zones, time zone, identities, proxy and service account are inputs.
