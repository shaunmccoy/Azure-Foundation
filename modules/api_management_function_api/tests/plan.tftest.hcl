# Offline tests: no Azure credentials needed. Run with `terraform test`.
mock_provider "azurerm" {}

variables {
  name                = "document-index"
  api_management_name = "org-cus-api-p-apim"
  resource_group_name = "rg"
  path                = "document-index"

  operations = {
    DocumentIndexScanStatus   = { method = "GET" }
    DocumentIndexUploadStatus = { method = "GET" }
  }

  backend = {
    url             = "https://org-cus-api-p-docindex-func.azurewebsites.net/api"
    function_app_id = "/subscriptions/00000000-0000-0000-0000-000000000201/resourceGroups/rg/providers/Microsoft.Web/sites/org-cus-api-p-docindex-func"
  }

  backend_auth = {
    type     = "managed_identity"
    resource = "api://document-index-functions"
  }
}

run "single_region_with_managed_identity" {
  command = plan

  assert {
    condition     = length(azurerm_api_management_api_operation.this) == 2 && length(azurerm_api_management_backend.this) == 1
    error_message = "Expected two operations and one backend."
  }

  assert {
    condition     = output.routes["DocumentIndexScanStatus"].gateway_path == "/document-index/DocumentIndexScanStatus" && output.routes["DocumentIndexScanStatus"].backend_url == "https://org-cus-api-p-docindex-func.azurewebsites.net/api/DocumentIndexScanStatus"
    error_message = "The route should map the gateway path to the function of the same name."
  }

  assert {
    condition     = strcontains(azurerm_api_management_api_policy.this.xml_content, "authentication-managed-identity resource=\"api://document-index-functions\"") && strcontains(azurerm_api_management_api_policy.this.xml_content, "set-backend-service backend-id=\"document-index-default\"")
    error_message = "The policy should route to the default backend and authenticate with the managed identity."
  }

  assert {
    condition     = azurerm_api_management_api.this.subscription_required == true && azurerm_api_management_api.this.protocols == toset(["https"])
    error_message = "The API must require a subscription key and HTTPS."
  }
}

run "regional_backends_route_by_gateway_region" {
  command = plan

  variables {
    regional_backends = {
      "East US 2" = { url = "https://org-eu2-api-r-docindex-func.azurewebsites.net/api" }
    }
  }

  assert {
    condition     = length(azurerm_api_management_backend.this) == 2
    error_message = "Expected a backend per region."
  }

  assert {
    condition     = strcontains(azurerm_api_management_api_policy.this.xml_content, "context.Deployment.Region == &quot;East US 2&quot;") && strcontains(azurerm_api_management_api_policy.this.xml_content, "backend-id=\"document-index-eastus2\"")
    error_message = "The East US 2 gateway should call the East US 2 Function App."
  }
}

run "function_key_from_named_value" {
  command = plan

  variables {
    backend_auth = {
      type        = "function_key"
      named_value = "docindex-function-key"
    }
  }

  assert {
    condition     = strcontains(azurerm_api_management_api_policy.this.xml_content, "{{docindex-function-key}}") && !strcontains(azurerm_api_management_api_policy.this.xml_content, "authentication-managed-identity")
    error_message = "The policy should send the function key from the named value."
  }
}

run "rejects_plain_http_backend" {
  command = plan

  variables {
    backend = { url = "http://org-cus-api-p-docindex-func.azurewebsites.net/api" }
  }

  expect_failures = [var.backend]
}

run "rejects_managed_identity_without_resource" {
  command = plan

  variables {
    backend_auth = { type = "managed_identity" }
  }

  expect_failures = [var.backend_auth]
}
