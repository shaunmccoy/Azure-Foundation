locals {
  # One backend per gateway region that has its own Function App, plus the default.
  backends = merge(
    { default = var.backend },
    { for region, backend in var.regional_backends : lower(replace(region, " ", "")) => merge(backend, { region = region }) },
  )

  auth_policy = {
    managed_identity = var.backend_auth.type != "managed_identity" ? "" : (
      var.backend_auth.client_id == null
      ? "<authentication-managed-identity resource=\"${var.backend_auth.resource}\" />"
      : "<authentication-managed-identity resource=\"${var.backend_auth.resource}\" client-id=\"${var.backend_auth.client_id}\" />"
    )
    function_key = var.backend_auth.type != "function_key" ? "" : join("", [
      "<set-header name=\"x-functions-key\" exists-action=\"override\">",
      "<value>{{${var.backend_auth.named_value}}}</value>",
      "</set-header>",
    ])
    none = ""
  }[var.backend_auth.type]

  # Each gateway region calls the Function App in its own region where one is listed.
  routing_policy = length(var.regional_backends) == 0 ? "<set-backend-service backend-id=\"${azurerm_api_management_backend.this["default"].name}\" />" : join("", concat(
    ["<choose>"],
    [for region in keys(var.regional_backends) :
      "<when condition=\"@(context.Deployment.Region == &quot;${region}&quot;)\"><set-backend-service backend-id=\"${azurerm_api_management_backend.this[lower(replace(region, " ", ""))].name}\" /></when>"
    ],
    ["<otherwise><set-backend-service backend-id=\"${azurerm_api_management_backend.this["default"].name}\" /></otherwise>", "</choose>"],
  ))

  # Failure capture. Policy expressions are C#; < > & are XML-escaped because the document is
  # sent as XML. The redaction below runs on every message before it is written.
  redact_statements = <<-CS
    text = System.Text.RegularExpressions.Regex.Replace(text, @"(?i)(authorization|connection\s*string)(""?\s*[:=]\s*""?)[^""\r\n]+", "$1$2***");
            text = System.Text.RegularExpressions.Regex.Replace(text, @"(?i)bearer\s+[A-Za-z0-9._~+/=-]+", "Bearer ***");
            text = System.Text.RegularExpressions.Regex.Replace(text, @"eyJ[A-Za-z0-9_-]{5,}\.[A-Za-z0-9_-]{5,}\.[A-Za-z0-9_-]*", "***");
            text = System.Text.RegularExpressions.Regex.Replace(text, @"(?i)([?&amp;](code|sig|subscription-key|access_token)=)[^&amp;\s""]+", "$1***");
            text = System.Text.RegularExpressions.Regex.Replace(text, @"(?i)([A-Za-z0-9_-]*(password|passwd|pwd|secret|token|api[-_]?key|subscription[-_]?key|functions-key))(""?\s*[:=]\s*""?)[^"",;&amp;\s]+", "$1$3***");
  CS

  backend_failure_policy = var.failure_logging == null ? "" : <<-XML
    <choose>
      <when condition="@(context.Response.StatusCode &gt;= 500)">
        <trace source="${var.name}" severity="error">
          <message>@{
            var text = context.Response.Body == null ? "" : context.Response.Body.As&lt;string&gt;(preserveContent: true);
            if (text.Length &gt; ${var.failure_logging.response_characters}) { text = text.Substring(0, ${var.failure_logging.response_characters}); }
            ${trimspace(local.redact_statements)}
            return string.Concat("Backend failure ", context.Response.StatusCode, " on ", context.Operation.Id, ": ", text);
          }</message>
          <metadata name="failureKind" value="backend" />
          <metadata name="operationId" value="@(context.Operation.Id)" />
          <metadata name="backendStatusCode" value="@(context.Response.StatusCode.ToString())" />
          <metadata name="gatewayRegion" value="@(context.Deployment.Region)" />
          <metadata name="correlationId" value="@(context.RequestId.ToString())" />
        </trace>
      </when>
    </choose>
  XML

  gateway_failure_policy = var.failure_logging == null ? "" : <<-XML
    <trace source="${var.name}" severity="error">
      <message>@{
            var text = string.Concat("Gateway failure on ", context.Operation?.Id, ": ", context.LastError?.Reason, " - ", context.LastError?.Message);
            ${trimspace(local.redact_statements)}
            return text;
          }</message>
      <metadata name="failureKind" value="gateway" />
      <metadata name="errorSource" value="@(context.LastError?.Source ?? string.Empty)" />
      <metadata name="errorReason" value="@(context.LastError?.Reason ?? string.Empty)" />
      <metadata name="errorScope" value="@(context.LastError?.Scope ?? string.Empty)" />
      <metadata name="errorSection" value="@(context.LastError?.Section ?? string.Empty)" />
      <metadata name="errorPolicyId" value="@(context.LastError?.PolicyId ?? string.Empty)" />
      <metadata name="gatewayRegion" value="@(context.Deployment.Region)" />
      <metadata name="correlationId" value="@(context.RequestId.ToString())" />
    </trace>
  XML

  policy_xml = <<-XML
    <policies>
      <inbound>
        <base />
        ${local.routing_policy}
        ${local.auth_policy}
      </inbound>
      <backend>
        <base />
      </backend>
      <outbound>
        <base />
        ${local.backend_failure_policy}
      </outbound>
      <on-error>
        <base />
        ${local.gateway_failure_policy}
      </on-error>
    </policies>
  XML
}

resource "azurerm_api_management_backend" "this" {
  for_each = local.backends

  name                = "${var.name}-${each.key}"
  resource_group_name = var.resource_group_name
  api_management_name = var.api_management_name
  title               = "${coalesce(var.display_name, var.name)} (${each.key})"
  protocol            = "http"
  url                 = each.value.url
  resource_id         = each.value.function_app_id == null ? null : "https://management.azure.com${each.value.function_app_id}"

  tls {
    validate_certificate_chain = true
    validate_certificate_name  = true
  }

  dynamic "circuit_breaker_rule" {
    for_each = var.circuit_breaker == null ? [] : [var.circuit_breaker]

    content {
      name                       = "server-errors"
      trip_duration              = circuit_breaker_rule.value.trip_duration
      accept_retry_after_enabled = true

      failure_condition {
        count             = circuit_breaker_rule.value.failure_count
        interval_duration = circuit_breaker_rule.value.interval

        status_code_range {
          min = 500
          max = 599
        }
      }
    }
  }
}

resource "azurerm_api_management_api" "this" {
  name                  = var.name
  resource_group_name   = var.resource_group_name
  api_management_name   = var.api_management_name
  revision              = "1"
  display_name          = coalesce(var.display_name, var.name)
  description           = var.description
  path                  = var.path
  protocols             = ["https"]
  subscription_required = var.subscription_required
}

resource "azurerm_api_management_api_operation" "this" {
  for_each = var.operations

  operation_id        = each.key
  api_name            = azurerm_api_management_api.this.name
  api_management_name = var.api_management_name
  resource_group_name = var.resource_group_name
  display_name        = coalesce(each.value.display_name, each.key)
  description         = each.value.description
  method              = each.value.method
  url_template        = coalesce(each.value.url_template, "/${each.key}")
}

resource "azurerm_api_management_api_policy" "this" {
  api_name            = azurerm_api_management_api.this.name
  api_management_name = var.api_management_name
  resource_group_name = var.resource_group_name
  xml_content         = local.policy_xml
}

# Request diagnostics for this API. Errors are always recorded; header values and query
# parameters that can carry credentials are masked, and bodies are not logged here.
resource "azurerm_api_management_api_diagnostic" "this" {
  count = var.diagnostics_enabled ? 1 : 0

  identifier               = "applicationinsights"
  api_name                 = azurerm_api_management_api.this.name
  api_management_name      = var.api_management_name
  resource_group_name      = var.resource_group_name
  api_management_logger_id = var.diagnostic_logger_id

  always_log_errors         = true
  log_client_ip             = true
  verbosity                 = "information"
  http_correlation_protocol = "W3C"

  frontend_request {
    body_bytes     = 0
    headers_to_log = ["X-Correlation-Id", "User-Agent", "Content-Type"]

    data_masking {
      dynamic "headers" {
        for_each = var.masked_headers

        content {
          mode  = "Mask"
          value = headers.value
        }
      }

      dynamic "query_params" {
        for_each = var.masked_query_parameters

        content {
          mode  = "Hide"
          value = query_params.value
        }
      }
    }
  }

  backend_request {
    body_bytes     = 0
    headers_to_log = ["X-Correlation-Id", "Content-Type"]

    data_masking {
      dynamic "headers" {
        for_each = var.masked_headers

        content {
          mode  = "Mask"
          value = headers.value
        }
      }

      dynamic "query_params" {
        for_each = var.masked_query_parameters

        content {
          mode  = "Hide"
          value = query_params.value
        }
      }
    }
  }

  backend_response {
    body_bytes     = 0
    headers_to_log = ["Content-Type", "Retry-After"]
  }

  frontend_response {
    body_bytes     = 0
    headers_to_log = ["Content-Type", "X-Correlation-Id"]
  }
}
