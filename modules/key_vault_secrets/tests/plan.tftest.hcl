# Offline tests: no Azure credentials needed. Run with `terraform test`.
mock_provider "azurerm" {}

variables {
  key_vault_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg/providers/Microsoft.KeyVault/vaults/example-kv"

  secrets = {
    "db-connection" = { expiration_date = "2027-12-31T00:00:00Z" }
    "api-key"       = { version = 2 }
  }

  secret_values = {
    "db-connection" = "test-only"
    "api-key"       = "test-only"
  }
}

run "writes_each_secret" {
  command = plan

  assert {
    condition     = length(azurerm_key_vault_secret.this) == 2
    error_message = "One secret per entry."
  }

  assert {
    condition     = azurerm_key_vault_secret.this["api-key"].value_wo_version == 2
    error_message = "The rotation version should be passed through."
  }
}

run "rejects_secret_without_value" {
  command = plan

  variables {
    secret_values = {
      "api-key" = "test-only"
    }
  }

  expect_failures = [var.secret_values]
}
