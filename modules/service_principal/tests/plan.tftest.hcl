# Offline tests: no Azure or Entra ID credentials needed. Run with `terraform test`.
mock_provider "azurerm" {}
mock_provider "azuread" {}
mock_provider "time" {}

variables {
  name        = "example-deployer"
  description = "Deploys the example application from its pipeline."

  federated_identity_credentials = {
    pipeline-production = {
      issuer  = "https://token.actions.githubusercontent.com"
      subject = "repo:example-org/example-repo:environment:production"
    }
  }

  role_assignments = {
    app_rg_contributor = {
      scope                = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/example-rg"
      role_definition_name = "Contributor"
    }
  }
}

run "federated_by_default" {
  command = plan

  assert {
    condition     = azuread_application.this.sign_in_audience == "AzureADMyOrg"
    error_message = "The app registration should be single-tenant."
  }

  assert {
    condition     = length(azuread_application_password.this) == 0 && length(azurerm_key_vault_secret.client_secret) == 0 && length(time_rotating.client_secret) == 0
    error_message = "No client secret may exist unless client_secret is set."
  }

  assert {
    condition     = azuread_application_federated_identity_credential.this["pipeline-production"].audiences == tolist(["api://AzureADTokenExchange"])
    error_message = "Federated credentials should default to the Entra ID token exchange audience."
  }

  assert {
    condition     = azurerm_role_assignment.this["app_rg_contributor"].principal_type == "ServicePrincipal" && azurerm_role_assignment.this["app_rg_contributor"].scope == "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/example-rg"
    error_message = "Each role_assignments entry should become one assignment at its own scope."
  }

  assert {
    condition     = output.client_secret_key_vault_secret_id == null
    error_message = "There is no Key Vault secret to point at without a client secret."
  }
}

run "client_secret_goes_to_key_vault_with_an_expiry" {
  command = plan

  variables {
    client_secret = {
      key_vault_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/example-rg/providers/Microsoft.KeyVault/vaults/example-kv"
    }
  }

  assert {
    condition     = time_rotating.client_secret[0].rotation_days == 90
    error_message = "The secret should rotate every 90 days by default."
  }

  assert {
    condition     = length(azuread_application_password.this) == 1
    error_message = "client_secret should create one application password."
  }

  assert {
    condition     = azurerm_key_vault_secret.client_secret[0].name == "example-deployer-client-secret" && azurerm_key_vault_secret.client_secret[0].key_vault_id == var.client_secret.key_vault_id
    error_message = "The secret should be stored in the caller's Key Vault under a name derived from the display name."
  }
}

run "rejects_expiry_not_after_rotation" {
  command = plan

  variables {
    client_secret = {
      key_vault_id  = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/example-rg/providers/Microsoft.KeyVault/vaults/example-kv"
      rotation_days = 90
      expiry_days   = 90
    }
  }

  expect_failures = [var.client_secret]
}

run "rejects_expiry_over_two_years" {
  command = plan

  variables {
    client_secret = {
      key_vault_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/example-rg/providers/Microsoft.KeyVault/vaults/example-kv"
      expiry_days  = 1095
    }
  }

  expect_failures = [var.client_secret]
}

run "rejects_non_https_issuer" {
  command = plan

  variables {
    federated_identity_credentials = {
      cluster = {
        issuer  = "http://issuer.example.com"
        subject = "system:serviceaccount:example:workload"
      }
    }
  }

  expect_failures = [var.federated_identity_credentials]
}

run "rejects_relative_role_scope" {
  command = plan

  variables {
    role_assignments = {
      bad = {
        scope                = "example-rg"
        role_definition_name = "Reader"
      }
    }
  }

  expect_failures = [var.role_assignments]
}
