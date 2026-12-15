# api_management

Creates an API Management service inside a virtual network: zone-redundant, optionally with a
gateway in additional regions, with the NSG it needs, Key Vault certificates, Application
Insights tracing and alerts.

```hcl
module "api_management" {
  source = "../../modules/api_management"

  name                       = "org-cus-api-p-apim"
  resource_group_name        = azurerm_resource_group.apim.name
  location                   = "centralus"
  publisher_name             = "Example Organisation"
  publisher_email            = "api-platform@example.com"
  subnet_id                  = var.apim_subnet_id
  log_analytics_workspace_id = var.log_analytics_workspace_id

  additional_locations = {
    eastus2 = { subnet_id = var.apim_subnet_id_eastus2 }
  }

  key_vault_ids          = { infra = var.key_vault_id }
  gateway_custom_domains = [{ host_name = "api.example.com", key_vault_certificate_id = var.certificate_id, default_ssl_binding = true }]
  global_policy_xml      = file("${path.module}/policies/global.xml")
  alerts                 = { action_group_id = var.action_group_id }
}
```

Defaults: Premium tier, three units across three zones, internal mode. Use `sku_tier = "Developer"`
with `capacity = 1` and `zones = []` outside production. See `configs/apim` for a full deployment.

## Changed from the legacy module

- Multi-region and availability zones; the legacy module was single-region.
- The module builds and attaches the subnet NSG, and a subnet is required (no public-only mode).
- Application Insights is workspace-based and written to with a managed identity, not an instrumentation key.
- TLS 1.2+, weak ciphers off, management API key access off, portal sign-up off.
- The service-wide policy is optional (`global_policy_xml`) and is a separate resource.
- Custom domains, named values from Key Vault, metric and health alerts, and a delete lock are new.
- In internal mode Azure does not route between regions or let you disable a regional gateway;
  put Application Gateway and Traffic Manager in front (`configs/hub-appgateway`, `configs/global-ingress`).
