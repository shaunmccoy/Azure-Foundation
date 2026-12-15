# cognitive_account

Creates a Cognitive Services (Azure AI services) account of any kind with Entra ID-only
authentication, a deny-by-default firewall, an optional private endpoint and diagnostics.

```hcl
module "language" {
  source = "../../modules/cognitive_account"

  name                       = "EXAMPLE-LANGUAGE"
  resource_group_name        = azurerm_resource_group.ai.name
  location                   = "centralus"
  kind                       = "TextAnalytics"
  log_analytics_workspace_id = var.log_analytics_workspace_id

  private_endpoint = {
    subnet_id            = var.private_link_subnet_id
    private_dns_zone_ids = [var.cognitive_dns_zone_id]
  }

  role_assignments = {
    app = { principal_id = var.app_principal_id, role_definition_name = "Cognitive Services User" }
  }
}
```

Model deployments (`azurerm_cognitive_deployment`) are left to the caller; use the `id` output.

## Changed from the legacy module

- Replaces `cognitive_services`. `cognitive_service_name` is now `name`; `sku_name` defaults to `S0`.
- Access keys are disabled and no longer output; clients use Entra ID roles (`role_assignments`).
- Public network access is off and the firewall denies by default; reach the account through
  `private_endpoint`, or open `network_acls` deliberately.
- A custom subdomain is always set (default: the lower-cased name). It is permanent.
- The virtual network and subnet lookups, which the legacy module never used, are gone.
- Managed identity, optional customer-managed key, outbound restriction and diagnostics are new.
