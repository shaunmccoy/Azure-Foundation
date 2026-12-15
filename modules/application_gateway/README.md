# application_gateway

Creates a zone-redundant, autoscaling Application Gateway v2 with a WAF policy, TLS certificates
from Key Vault, and listeners, pools, probes and rules passed as maps.

```hcl
module "application_gateway" {
  source = "../../modules/application_gateway"

  name                       = "CUS-HUB-P-APP-GATEWAY"
  resource_group_name        = azurerm_resource_group.app_gateway.name
  location                   = "centralus"
  subnet_id                  = var.app_gateway_subnet_id
  public_ip_address_id       = module.public_ip.id
  identity_ids               = [module.identity.id]
  log_analytics_workspace_id = var.log_analytics_workspace_id

  ssl_certificates = { site = "https://example-kv.vault.azure.net/secrets/site" }
  listeners = {
    https = { port = 443, ssl_certificate_name = "site" }
    http  = { port = 80, protocol = "Http" }
  }
  backend_pools    = { app = { fqdns = ["app.internal.example.com"] } }
  backend_settings = { app = { probe_name = "app", pick_host_name_from_backend_address = true } }
  probes           = { app = { path = "/health" } }
  routing_rules = {
    app      = { priority = 100, listener_name = "https", backend_pool_name = "app", backend_settings_name = "app" }
    redirect = { priority = 200, listener_name = "http", redirect_to_listener = "https" }
  }
}
```

## Changed from the legacy module

- WAF v2 with managed rules, three zones and autoscaling instead of two fixed Standard_v2 instances.
- HTTPS listeners with Key Vault certificates, a TLS 1.2+ policy and HTTP-to-HTTPS redirects.
- Health probes work; the legacy module had them commented out.
- Inputs are typed maps keyed by name instead of untyped lists.
- Access, performance and firewall logs go to Log Analytics.
