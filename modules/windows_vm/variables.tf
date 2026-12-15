variable "name" {
  description = "Virtual machine name. Also used as the prefix for the NIC and disk names."
  type        = string
}

variable "computer_name" {
  description = "Windows host name (at most 15 characters). Defaults to name, which must then fit the same limit."
  type        = string
  default     = null

  validation {
    condition     = length(coalesce(var.computer_name, var.name)) <= 15
    error_message = "Windows host names are limited to 15 characters: shorten name or set computer_name."
  }
}

variable "resource_group_name" {
  description = "Resource group that holds the virtual machine."
  type        = string
}

variable "location" {
  description = "Azure region."
  type        = string
}

variable "subnet_id" {
  description = "Subnet the network interface attaches to."
  type        = string
}

variable "private_ip_address" {
  description = "Static private IP address. Null lets Azure assign one from the subnet."
  type        = string
  default     = null
}

variable "accelerated_networking_enabled" {
  description = "Enable accelerated networking on the NIC. The VM size must support it."
  type        = bool
  default     = false
}

variable "size" {
  description = "VM size."
  type        = string
  default     = "Standard_D2s_v5"
}

variable "zone" {
  description = "Availability zone (1, 2 or 3) the VM and its disks are pinned to. Null deploys regionally, for regions without zones."
  type        = string
  default     = null

  validation {
    condition     = var.zone == null || contains(["1", "2", "3"], coalesce(var.zone, "none"))
    error_message = "zone must be \"1\", \"2\", \"3\" or null."
  }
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
  description = "Marketplace image to boot from. Set this or source_image_id, not both."
  type = object({
    publisher = string
    offer     = string
    sku       = string
    version   = optional(string, "latest")
  })
  default = null
}

variable "plan" {
  description = "Marketplace plan, when the image (or the image a gallery image was built from) carries purchase terms."
  type = object({
    name      = string
    product   = string
    publisher = string
  })
  default = null
}

variable "trusted_launch_enabled" {
  description = "Enable Trusted Launch (secure boot and vTPM). Needs a Generation 2 image; set false only for Generation 1 images."
  type        = bool
  default     = true
}

variable "encryption_at_host_enabled" {
  description = "Encrypt temp disks and caches on the host. The subscription must have the EncryptionAtHost feature registered."
  type        = bool
  default     = false
}

variable "admin_username" {
  description = "Local administrator account."
  type        = string
  default     = "azureadmin"
}

variable "key_vault_id" {
  description = "Key Vault that stores the generated administrator password. Terraform's identity needs Key Vault Secrets Officer on it and network access to it."
  type        = string
}

variable "admin_password_secret_name" {
  description = "Name of the Key Vault secret holding the administrator password. Defaults to <name>-admin-password."
  type        = string
  default     = null
}

variable "admin_password_secret_expiration_date" {
  description = "Optional expiry (RFC 3339) recorded on the secret, for vaults whose policy requires one. It does not rotate the password."
  type        = string
  default     = null
}

variable "timezone" {
  description = "Windows time zone name, e.g. \"W. Europe Standard Time\". Null keeps UTC."
  type        = string
  default     = null
}

variable "license_type" {
  description = "Azure Hybrid Benefit: Windows_Server or Windows_Client when you own the licences. Null pays as you go."
  type        = string
  default     = null
}

variable "os_disk" {
  description = "OS disk settings. A null disk_size_gb keeps the image's size."
  type = object({
    caching                = optional(string, "ReadWrite")
    storage_account_type   = optional(string, "StandardSSD_LRS")
    disk_size_gb           = optional(number)
    disk_encryption_set_id = optional(string)
  })
  default = {}
}

variable "data_disks" {
  description = "Empty managed data disks keyed by a short static name (used in the disk name), attached at `lun`."
  type = map(object({
    lun                    = number
    disk_size_gb           = number
    storage_account_type   = optional(string, "StandardSSD_LRS")
    caching                = optional(string, "ReadWrite")
    disk_encryption_set_id = optional(string)
  }))
  default = {}

  validation {
    condition     = length(distinct([for disk in var.data_disks : disk.lun])) == length(var.data_disks)
    error_message = "Each data disk needs its own lun."
  }
}

variable "system_assigned_identity_enabled" {
  description = "Give the VM a system-assigned managed identity. Always on when entra_login_enabled is true."
  type        = bool
  default     = false
}

variable "identity_ids" {
  description = "User-assigned managed identities to attach."
  type        = list(string)
  default     = []
}

variable "entra_login_enabled" {
  description = "Install the Microsoft Entra login extension so people sign in over RDP with their own identity and an Azure role instead of the local account."
  type        = bool
  default     = false
}

variable "patch_mode" {
  description = "Guest patching: AutomaticByOS (Windows Update), AutomaticByPlatform (Azure-orchestrated) or Manual."
  type        = string
  default     = "AutomaticByOS"

  validation {
    condition     = contains(["AutomaticByOS", "AutomaticByPlatform", "Manual"], var.patch_mode)
    error_message = "patch_mode must be AutomaticByOS, AutomaticByPlatform or Manual."
  }
}

variable "patch_assessment_mode" {
  description = "ImageDefault, or AutomaticByPlatform for periodic assessment by Azure Update Manager."
  type        = string
  default     = "ImageDefault"

  validation {
    condition     = contains(["ImageDefault", "AutomaticByPlatform"], var.patch_assessment_mode)
    error_message = "patch_assessment_mode must be ImageDefault or AutomaticByPlatform."
  }
}

variable "log_analytics_workspace_id" {
  description = "Log Analytics workspace that receives NIC metrics."
  type        = string
}

variable "tags" {
  description = "Tags applied to every resource."
  type        = map(string)
  default     = {}
}
