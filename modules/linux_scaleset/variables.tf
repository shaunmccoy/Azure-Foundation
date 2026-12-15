variable "name" {
  description = "Scale set name."
  type        = string
}

variable "resource_group_name" {
  description = "Resource group that holds the scale set."
  type        = string
}

variable "location" {
  description = "Azure region."
  type        = string
}

variable "subnet_id" {
  description = "Subnet the instances attach to."
  type        = string
}

variable "sku" {
  description = "VM size."
  type        = string
  default     = "Standard_D2s_v5"
}

variable "instances" {
  description = "Initial instance count. Azure DevOps scale-set agent pools manage capacity themselves, so 0 is normal."
  type        = number
  default     = 0
}

variable "zones" {
  description = "Availability zones to spread instances across."
  type        = list(string)
  default     = ["1", "2", "3"]
}

variable "zone_balance" {
  description = "Require an even spread across zones instead of best effort. Changing it replaces the scale set."
  type        = bool
  default     = false
}

variable "upgrade_mode" {
  description = "How model changes reach existing instances: Manual (what Azure DevOps agent pools need) or Automatic."
  type        = string
  default     = "Manual"

  validation {
    condition     = contains(["Manual", "Automatic"], var.upgrade_mode)
    error_message = "upgrade_mode must be Manual or Automatic. Rolling upgrades need a health probe and are not offered."
  }
}

variable "overprovision" {
  description = "Let Azure create extra instances and delete the surplus. Leave false for Azure DevOps agent pools."
  type        = bool
  default     = false
}

variable "computer_name_prefix" {
  description = "Host name prefix for the instances. Defaults to the scale set name."
  type        = string
  default     = null
}

variable "os_disk" {
  description = <<-EOT
    OS disk settings. `ephemeral = true` keeps the OS disk on the host's cache or temp disk
    (fast reimage, no disk cost; needs caching ReadOnly, Standard_LRS and a VM size with
    enough local storage). A null disk_size_gb keeps the image's size.
  EOT
  type = object({
    caching              = optional(string, "ReadOnly")
    storage_account_type = optional(string, "StandardSSD_LRS")
    disk_size_gb         = optional(number)
    ephemeral            = optional(bool, false)
    ephemeral_placement  = optional(string, "CacheDisk")
  })
  default = {}

  validation {
    condition     = !var.os_disk.ephemeral || (var.os_disk.caching == "ReadOnly" && var.os_disk.storage_account_type == "Standard_LRS")
    error_message = "An ephemeral OS disk needs caching = \"ReadOnly\" and storage_account_type = \"Standard_LRS\"."
  }
}

variable "load_balancer_backend_address_pool_ids" {
  description = "Load balancer backend address pools the instances join."
  type        = list(string)
  default     = []
}

variable "source_image_id" {
  description = "Compute gallery image (or image version) ID to boot from. Set this or source_image_reference, not both."
  type        = string
  default     = null

  validation {
    condition     = (var.source_image_id == null) != (var.source_image_reference == null)
    error_message = "Set exactly one of source_image_id and source_image_reference."
  }
}

variable "source_image_reference" {
  description = "Marketplace image to boot from (Generation 2: trusted launch is enabled). Set this or source_image_id, not both."
  type = object({
    publisher = string
    offer     = string
    sku       = string
    version   = optional(string, "latest")
  })
  default = null
}

variable "plan" {
  description = "Marketplace plan, when the image was built from a marketplace offer."
  type = object({
    name      = string
    product   = string
    publisher = string
  })
  default = null
}

variable "admin_username" {
  description = "Local administrator account."
  type        = string
  default     = "azdoagent"
}

variable "ssh_public_key" {
  description = "SSH public key for the administrator account. Password login is disabled."
  type        = string
}

variable "custom_data" {
  description = "Base64-encoded cloud-init payload."
  type        = string
  default     = null
  sensitive   = true
}

variable "identity_ids" {
  description = "User-assigned managed identities to attach."
  type        = list(string)
  default     = []
}

variable "system_assigned_identity_enabled" {
  description = "Give the scale set a system-assigned managed identity."
  type        = bool
  default     = false
}

variable "tags" {
  description = "Tags applied to every resource."
  type        = map(string)
  default     = {}
}
