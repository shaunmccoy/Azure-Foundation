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

run "failures_are_captured_without_credentials" {
  command = plan

  variables {
    diagnostics_enabled  = true
    diagnostic_logger_id = "/subscriptions/00000000-0000-0000-0000-000000000201/resourceGroups/rg/providers/Microsoft.ApiManagement/service/org-cus-api-p-apim/loggers/applicationinsights"
  }

  assert {
    condition     = strcontains(azurerm_api_management_api_policy.this.xml_content, "failureKind\" value=\"backend\"") && strcontains(azurerm_api_management_api_policy.this.xml_content, "failureKind\" value=\"gateway\"")
    error_message = "Backend and gateway failures should both be traced."
  }

  assert {
    condition     = strcontains(azurerm_api_management_api_policy.this.xml_content, "context.LastError?.Reason") && strcontains(azurerm_api_management_api_policy.this.xml_content, "Regex.Replace")
    error_message = "Traces should carry the error details and pass through redaction."
  }

  assert {
    condition     = !strcontains(azurerm_api_management_api_policy.this.xml_content, "context.Request.Headers") && !strcontains(azurerm_api_management_api_policy.this.xml_content, "context.Subscription.Key")
    error_message = "The failure policy must not read request headers or subscription keys."
  }

  assert {
    condition = alltrue([
      for header in ["Authorization", "Ocp-Apim-Subscription-Key", "x-functions-key"] :
      contains([for h in azurerm_api_management_api_diagnostic.this[0].frontend_request[0].data_masking[0].headers : h.value], header)
    ])
    error_message = "Credential-bearing headers must be masked in diagnostics."
  }

  assert {
    condition     = contains([for q in azurerm_api_management_api_diagnostic.this[0].frontend_request[0].data_masking[0].query_params : q.value], "code") && azurerm_api_management_api_diagnostic.this[0].frontend_request[0].body_bytes == 0
    error_message = "The function key query parameter must be hidden and bodies must not be logged."
  }
}

run "failure_logging_can_be_disabled" {
  command = plan

  variables {
    failure_logging = null
  }

  assert {
    condition     = !strcontains(azurerm_api_management_api_policy.this.xml_content, "failureKind") && length(azurerm_api_management_api_diagnostic.this) == 0
    error_message = "No failure traces or API diagnostic when disabled and no logger is given."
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
