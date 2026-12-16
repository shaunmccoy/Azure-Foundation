subscription_id     = "00000000-0000-0000-0000-000000000002"
hub_subscription_id = "00000000-0000-0000-0000-000000000002"
tenant_id           = "00000000-0000-0000-0000-000000000000"

org_code      = "org"
env           = "PRODDR"
tla           = "HUB"
business_unit = "INFR"
cost_center   = "0000"
location      = "eastus2"

waf_mode     = "Prevention"
min_capacity = 2

# Certificates live in the hub INFRA Key Vault. Use versionless secret IDs so renewals roll out by themselves.
ssl_certificates = {
  "api-example-com" = "https://eu2-hub-r-infra-kv.vault.azure.net/secrets/api-example-com"
}

listeners = {
  https = { port = 443, host_names = ["api.example.com"], ssl_certificate_name = "api-example-com" }
  http  = { port = 80, protocol = "Http", host_names = ["api.example.com"] }
}

# The regional API Management gateway (internal VNet mode), resolved through private DNS.
backend_pools = {
  apim = { fqdns = ["api-eu2.internal.example.com"] }
}

backend_settings = {
  apim = { host_name = "api.example.com", probe_name = "apim" }
}

# API Management's built-in health endpoint.
probes = {
  apim = { path = "/status-0123456789abcdef", host = "api.example.com" }
}

routing_rules = {
  api           = { priority = 100, listener_name = "https", backend_pool_name = "apim", backend_settings_name = "apim" }
  http-redirect = { priority = 200, listener_name = "http", redirect_to_listener = "https" }
}
