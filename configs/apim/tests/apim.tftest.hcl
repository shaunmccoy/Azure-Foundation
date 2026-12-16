# Offline tests: no Azure credentials needed. scripts/validate.sh runs them once per environment file.
mock_provider "azurerm" {
  mock_resource "azurerm_user_assigned_identity" {
    defaults = {
      id           = "/subscriptions/00000000-0000-0000-0000-000000000201/resourceGroups/CUS-API-P-APIM-RG/providers/Microsoft.ManagedIdentity/userAssignedIdentities/apim-identity"
      principal_id = "00000000-0000-0000-0000-0000000000aa"
      client_id    = "00000000-0000-0000-0000-0000000000ab"
    }
  }

  mock_resource "azurerm_api_management" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000201/resourceGroups/CUS-API-P-APIM-RG/providers/Microsoft.ApiManagement/service/org-cus-api-p-apim"
    }
  }

  mock_resource "azurerm_application_insights" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000201/resourceGroups/CUS-API-P-APIM-RG/providers/Microsoft.Insights/components/apim-appinsights"
    }
  }

  mock_resource "azurerm_api_management_logger" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000201/resourceGroups/CUS-API-P-APIM-RG/providers/Microsoft.ApiManagement/service/org-cus-api-p-apim/loggers/applicationinsights"
    }
  }

  mock_resource "azurerm_api_management_product" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000201/resourceGroups/CUS-API-P-APIM-RG/providers/Microsoft.ApiManagement/service/org-cus-api-p-apim/products/document-index-consumers"
    }
  }

  mock_resource "azurerm_public_ip" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000201/resourceGroups/CUS-API-P-APIM-RG/providers/Microsoft.Network/publicIPAddresses/apim-pip"
    }
  }

  mock_resource "azurerm_network_security_group" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000201/resourceGroups/CUS-API-P-APIM-RG/providers/Microsoft.Network/networkSecurityGroups/apim-nsg"
    }
  }
}

run "plans_with_environment_file" {
  command = plan

  assert {
    condition     = length(azurerm_private_dns_a_record.gateway) == 1 + length(var.additional_regions)
    error_message = "There should be one private DNS record per gateway region."
  }

  assert {
    condition     = var.env != "PROD" || (var.sku_tier == "Premium" && length(var.zones) == 3 && length(var.additional_regions) >= 1)
    error_message = "Production must be Premium, zone-redundant and multi-region."
  }
}

run "document_index_api_is_routed_to_the_function_app" {
  command = plan

  assert {
    condition     = output.api_routes["document-index"]["DocumentIndexScanStatus"].gateway_path == "/document-index/DocumentIndexScanStatus" && output.api_routes["document-index"]["DocumentIndexUploadStatus"].gateway_path == "/document-index/DocumentIndexUploadStatus"
    error_message = "Both Document Index operations should be published under /document-index."
  }

  assert {
    condition = alltrue([
      for route in values(output.api_routes["document-index"]) :
      startswith(route.backend_url, "${var.function_apis["document-index"].backend.url}/DocumentIndex")
    ])
    error_message = "Each route must forward to this environment's Function App."
  }

  assert {
    condition     = strcontains(var.function_apis["document-index"].backend.url, "-${lower(var.env_code[var.env])}-docindex-func")
    error_message = "This environment file points at another environment's Function App."
  }

  assert {
    condition     = length(module.function_api["document-index"].routes) == 2 && contains(keys(var.api_products["document-index-consumers"].subscriptions), "mulesoft")
    error_message = "MuleSoft should have a subscription to the Document Index API."
  }

  assert {
    condition     = alltrue([for api in values(var.function_apis) : contains(["none", "managed_identity", "function_key"], api.backend_auth.type)])
    error_message = "backend_auth.type must be one of the supported options."
  }

  assert {
    condition     = alltrue([for product in values(var.api_products) : product.key_vault_id == null])
    error_message = "No credential store is configured for subscription keys until that decision is made."
  }

  assert {
    condition     = startswith(output.gateway_base_url, "https://")
    error_message = "The gateway base URL used by the deployment checks must be HTTPS."
  }

  assert {
    condition     = var.virtual_network_type == "Internal"
    error_message = "The gateway must stay private: internal virtual network mode in every environment."
  }

  assert {
    condition     = alltrue([for b in concat([var.function_apis["document-index"].backend], values(var.function_apis["document-index"].regional_backends)) : b.function_app_id != null])
    error_message = "Each backend needs its Function App ID, so it can be matched to the private endpoint in the API spoke."
  }

  assert {
    condition     = length(var.function_apis["document-index"].regional_backends) == length(var.additional_regions)
    error_message = "Each additional gateway region needs its own Function App backend."
  }
}

run "rejects_product_for_unknown_api" {
  command = plan

  variables {
    api_products = {
      orphan = { apis = ["not-an-api"] }
    }
  }

  expect_failures = [var.api_products]
}

run "rejects_multi_region_on_developer_tier" {
  command = plan

  variables {
    sku_tier = "Developer"
    capacity = 1
    zones    = []
    additional_regions = {
      eastus2 = {
        subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000201/resourceGroups/EU2-API-R-NET-RG/providers/Microsoft.Network/virtualNetworks/EU2-API-R-VNET/subnets/APIManagement"
      }
    }
  }

  expect_failures = [var.additional_regions]
}

run "rejects_units_that_do_not_spread_across_zones" {
  command = plan

  variables {
    sku_tier = "Premium"
    capacity = 2
    zones    = ["1", "2", "3"]
  }

  expect_failures = [var.capacity]
}
