# Uses write-only arguments (Terraform 1.11+): the value reaches Key Vault but is kept out of
# state. Terraform cannot detect drift in a write-only value, so rotation is explicit: change
# the value and bump that secret's `version`.
resource "azurerm_key_vault_secret" "this" {
  for_each = var.secrets

  name             = each.key
  key_vault_id     = var.key_vault_id
  value_wo         = var.secret_values[each.key]
  value_wo_version = each.value.version
  content_type     = each.value.content_type
  not_before_date  = each.value.not_before_date
  expiration_date  = each.value.expiration_date
  tags             = var.tags
}
