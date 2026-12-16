variable "num_agents" {
  description = "Number of agent virtual machines to create."
  type        = number
}

variable "resource_group_name" {
  description = "Resource group that holds the agent VMs."
  type        = string
}

variable "location" {
  description = "Azure region."
  type        = string
}

variable "subnet_id" {
  description = "Subnet the agent VMs attach to. It needs outbound HTTPS to Azure DevOps (directly or through proxy_url)."
  type        = string
}

variable "nsg_name" {
  description = "Name of the network security group created for the agent NICs."
  type        = string
}

variable "rdp_source_address_prefixes" {
  description = "Address prefixes allowed to reach RDP, e.g. the Azure Bastion subnet. Empty (the default) leaves no inbound port open."
  type        = list(string)
  default     = []
}

variable "vm_name_prefix" {
  description = "Prefix for VM, NIC and disk names. At most 7 characters: Windows host names are limited to 15."
  type        = string
  default     = "AGENT"

  validation {
    condition     = can(regex("^[A-Za-z0-9][A-Za-z0-9-]{0,6}$", var.vm_name_prefix))
    error_message = "vm_name_prefix must be 1-7 letters, digits or hyphens, not starting with a hyphen."
  }
}

variable "agent_vm_size" {
  description = "VM size."
  type        = string
  default     = "Standard_D2s_v5"
}

variable "zones" {
  description = "Availability zones the VMs are spread across in turn. Use [] in regions without zones."
  type        = list(string)
  default     = ["1", "2", "3"]
}

variable "source_image_id" {
  description = "Compute gallery image (or image version) ID to boot from. When set it replaces windows_image. Must be Generation 2."
  type        = string
  default     = null
}

variable "windows_image" {
  description = "Marketplace image for the agents, used unless source_image_id is set. Must be a Gen2 image (trusted launch is enabled)."
  type = object({
    publisher = string
    offer     = string
    sku       = string
    version   = optional(string, "latest")
  })
  default = {
    publisher = "MicrosoftWindowsServer"
    offer     = "WindowsServer"
    sku       = "2025-datacenter-azure-edition"
  }
}

variable "os_disk_size_gb" {
  description = "OS disk size. Null keeps the image's size."
  type        = number
  default     = null
}

variable "timezone" {
  description = "Windows time zone name, e.g. \"W. Europe Standard Time\". Null keeps UTC."
  type        = string
  default     = null
}

variable "admin_username" {
  description = "Local administrator account. Its password is generated per VM and stored in key_vault_id."
  type        = string
  default     = "azdoagent"
}

variable "key_vault_id" {
  description = "Key Vault that stores the generated administrator passwords (secret <vm name>-admin-password). Terraform's identity needs Key Vault Secrets Officer on it and network access to it."
  type        = string
}

variable "managed_identity_ids" {
  description = "User-assigned managed identities to attach to the VMs."
  type        = list(string)
  default     = []
}

variable "system_assigned_identity_enabled" {
  description = "Give each VM a system-assigned managed identity (see the principal_ids output)."
  type        = bool
  default     = false
}

variable "devops_url" {
  description = "Azure DevOps organisation URL, e.g. https://dev.azure.com/example-org."
  type        = string

  validation {
    condition     = startswith(var.devops_url, "https://")
    error_message = "devops_url must be an https:// URL."
  }
}

variable "agent_pool_name" {
  description = "Azure DevOps agent pool the agents join."
  type        = string
}

variable "agent_pat_token" {
  description = "Personal access token (Agent Pools: Read & manage) used once, at first boot, to register the agents."
  type        = string
  sensitive   = true
}

variable "agent_version" {
  description = "Azure Pipelines agent version to install."
  type        = string
  default     = "5.283.1"
  nullable    = false
}

variable "agents_per_vm" {
  description = "Number of agent instances to run on each VM."
  type        = number
  default     = 1

  validation {
    condition     = var.agents_per_vm >= 1 && floor(var.agents_per_vm) == var.agents_per_vm
    error_message = "agents_per_vm must be a whole number of at least 1."
  }
}

variable "agent_service_account" {
  description = "Built-in account the agent service runs as. Use NT AUTHORITY\\SYSTEM only when builds need local administrator rights."
  type        = string
  default     = "NT AUTHORITY\\NETWORK SERVICE"

  validation {
    condition     = contains(["NT AUTHORITY\\NETWORK SERVICE", "NT AUTHORITY\\LOCAL SERVICE", "NT AUTHORITY\\SYSTEM"], var.agent_service_account)
    error_message = "agent_service_account must be NT AUTHORITY\\NETWORK SERVICE, NT AUTHORITY\\LOCAL SERVICE or NT AUTHORITY\\SYSTEM."
  }
}

variable "proxy_url" {
  description = "Optional proxy URL used to download the agent and by the agents themselves."
  type        = string
  default     = null
}

variable "log_analytics_workspace_id" {
  description = "Log Analytics workspace that receives diagnostics."
  type        = string
}

variable "tags" {
  description = "Tags applied to every resource."
  type        = map(string)
  default     = {}
}
