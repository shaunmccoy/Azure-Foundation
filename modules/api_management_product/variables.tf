variable "product_id" {
  description = "Product identifier within the API Management service, e.g. document-index-consumers."
  type        = string
}

variable "api_management_name" {
  description = "API Management service that holds the product."
  type        = string
}

variable "resource_group_name" {
  description = "Resource group of the API Management service."
  type        = string
}

variable "display_name" {
  description = "Name shown in the developer portal. Defaults to product_id."
  type        = string
  default     = null
}

variable "description" {
  description = "Who the product is for."
  type        = string
  default     = null
}

variable "api_names" {
  description = "APIs the product grants access to."
  type        = set(string)
}

variable "subscriptions" {
  description = "One subscription (its own pair of keys) per consuming system: any static key => display name."
  type        = map(string)
  default     = {}
}

variable "key_vault_id" {
  description = "Key Vault that receives each subscription's primary key as secret apim-<product>-<consumer>. Null skips it; hand keys out from the portal instead."
  type        = string
  default     = null
}
