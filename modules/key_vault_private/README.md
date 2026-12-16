# key_vault_private

Creates a Key Vault that is reachable only through a private endpoint and authorises with Azure RBAC.

```hcl
module "key_vault" {
  source = "../../modules/key_vault_private"

  name                       = "CUS-BU1-P-INFRA-KV"
  resource_group_name        = azurerm_resource_group.keyvault.name
  location                   = "centralus"
  tenant_id                  = var.tenant_id
  private_endpoint_subnet_id = var.private_link_subnet_id
  private_dns_zone_ids       = [var.vault_dns_zone_id]
  log_analytics_workspace_id = var.log_analytics_workspace_id

  role_assignments = {
    app = { principal_id = var.app_principal_id, role_definition_name = "Key Vault Secrets User" }
  }
}
```

Write secrets with `modules/key_vault_secrets`.

## Changed from the legacy modules

- One module replaces `key_vault`, `key_vault-PrivateLink`, `key_vault_access_policy` and
  `keyvault_with_permissions`.
- Azure RBAC role assignments replace access policies.
- Purge protection is always on and public network access is always off.
- The tenant and the principals are explicit inputs; nothing is taken from the identity running Terraform.
