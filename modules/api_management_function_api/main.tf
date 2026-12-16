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
      </outbound>
      <on-error>
        <base />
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
