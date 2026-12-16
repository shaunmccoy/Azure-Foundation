# APIs published on the gateway and who may call them.
#
#   consumer (e.g. MuleSoft) --> APIM gateway --> private endpoint --> Function App
#
# Routes differ per environment only in the Function App they point at, so the whole mapping
# lives in environments/*.tfvars (function_apis and api_products).

module "function_api" {
  source   = "../../modules/api_management_function_api"
  for_each = var.function_apis

  name                = each.key
  api_management_name = module.api_management.name
  resource_group_name = azurerm_resource_group.apim.name
  display_name        = each.value.display_name
  description         = each.value.description
  path                = each.value.path
  operations          = each.value.operations
  backend             = each.value.backend
  regional_backends   = each.value.regional_backends

  # Failure traces and masked request diagnostics go to the service's Application Insights.
  diagnostics_enabled  = true
  diagnostic_logger_id = module.api_management.application_insights_logger_id

  # Managed identity calls use the service's user-assigned identity unless another is named.
  # Its principal ID (output "identity") is what each Function App must admit.
  backend_auth = merge(each.value.backend_auth, each.value.backend_auth.type != "managed_identity" ? {} : {
    client_id = coalesce(each.value.backend_auth.client_id, module.api_management.identity.client_id)
  })

  # Named values a function_key policy refers to are created with the service.
  depends_on = [module.api_management]
}

module "api_product" {
  source   = "../../modules/api_management_product"
  for_each = var.api_products

  product_id          = each.key
  api_management_name = module.api_management.name
  resource_group_name = azurerm_resource_group.apim.name
  display_name        = each.value.display_name
  description         = each.value.description
  api_names           = [for api in each.value.apis : module.function_api[api].name]
  subscriptions       = each.value.subscriptions
  key_vault_id        = each.value.key_vault_id
}
