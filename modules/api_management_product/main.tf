# A product groups APIs for a set of consumers. Each consumer gets its own subscription, so one
# consumer's key can be rotated or suspended without touching the others, and gateway logs
# show who made each call.
resource "azurerm_api_management_product" "this" {
  product_id            = var.product_id
  api_management_name   = var.api_management_name
  resource_group_name   = var.resource_group_name
  display_name          = coalesce(var.display_name, var.product_id)
  description           = var.description
  published             = true
  subscription_required = true
  approval_required     = false
}

resource "azurerm_api_management_product_api" "this" {
  for_each = var.api_names

  api_name            = each.value
  product_id          = azurerm_api_management_product.this.product_id
  api_management_name = var.api_management_name
  resource_group_name = var.resource_group_name
}

resource "azurerm_api_management_subscription" "this" {
  for_each = var.subscriptions

  subscription_id     = "${var.product_id}-${each.key}"
  display_name        = each.value
  api_management_name = var.api_management_name
  resource_group_name = var.resource_group_name
  product_id          = azurerm_api_management_product.this.id
  state               = "active"
  allow_tracing       = false
}

resource "azurerm_key_vault_secret" "subscription_key" {
  for_each = var.key_vault_id == null ? {} : var.subscriptions

  name         = "apim-${var.product_id}-${each.key}"
  key_vault_id = var.key_vault_id
  value        = azurerm_api_management_subscription.this[each.key].primary_key
  content_type = "API Management subscription key for ${each.value}"
}
