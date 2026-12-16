# Offline tests: no Azure credentials needed. Run with `terraform test`.
mock_provider "azurerm" {
  mock_resource "azurerm_api_management_product" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000201/resourceGroups/rg/providers/Microsoft.ApiManagement/service/org-cus-api-p-apim/products/document-index-consumers"
    }
  }
}

variables {
  product_id          = "document-index-consumers"
  api_management_name = "org-cus-api-p-apim"
  resource_group_name = "rg"
  api_names           = ["document-index"]

  subscriptions = {
    mulesoft = "MuleSoft integration platform"
    portal   = "Internal web portal"
  }
}

run "one_subscription_per_consumer" {
  command = plan

  assert {
    condition     = length(azurerm_api_management_subscription.this) == 2 && length(azurerm_api_management_product_api.this) == 1
    error_message = "Expected a subscription per consumer and one API link."
  }

  assert {
    condition     = azurerm_api_management_product.this.subscription_required == true && azurerm_api_management_subscription.this["mulesoft"].allow_tracing == false
    error_message = "The product must require a subscription and tracing must stay off."
  }

  assert {
    condition     = length(azurerm_key_vault_secret.subscription_key) == 0
    error_message = "Keys go to Key Vault only when key_vault_id is set."
  }
}

run "keys_stored_in_key_vault" {
  command = plan

  variables {
    key_vault_id = "/subscriptions/00000000-0000-0000-0000-000000000201/resourceGroups/rg/providers/Microsoft.KeyVault/vaults/example-kv"
  }

  assert {
    condition     = azurerm_key_vault_secret.subscription_key["mulesoft"].name == "apim-document-index-consumers-mulesoft"
    error_message = "Unexpected Key Vault secret name."
  }
}
