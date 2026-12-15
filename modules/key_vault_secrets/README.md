# key_vault_secrets

Writes a set of secrets to an existing Key Vault without keeping their values in Terraform state.

```hcl
module "secrets" {
  source = "../../modules/key_vault_secrets"

  key_vault_id = module.key_vault.id

  secrets = {
    "db-connection" = { expiration_date = "2027-12-31T00:00:00Z" }
    "api-key"       = { version = 2 }
  }

  # Supplied at run time, for example TF_VAR_secret_values or an ephemeral resource.
  secret_values = var.secret_values
}
```

The identity running Terraform needs the Key Vault Secrets Officer role and network access to
the vault's private endpoint.

## Changed from the legacy module

- Values use write-only arguments, so they no longer appear in state or plan files.
- Rotation is explicit: change the value and bump that secret's `version`.
- Dates are set per secret instead of once for all secrets.
