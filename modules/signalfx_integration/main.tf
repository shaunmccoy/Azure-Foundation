resource "signalfx_azure_integration" "this" {
  name        = var.name
  enabled     = var.enabled
  environment = var.environment

  tenant_id  = var.tenant_id
  app_id     = var.client_id
  secret_key = var.client_secret

  subscriptions       = var.subscriptions
  services            = var.services
  additional_services = length(var.additional_services) == 0 ? null : var.additional_services

  poll_rate                = var.poll_rate
  import_azure_monitor     = var.import_azure_monitor
  sync_guest_os_namespaces = var.sync_guest_os_namespaces
  use_batch_api            = var.use_batch_api
  named_token              = var.named_token

  dynamic "custom_namespaces_per_service" {
    for_each = var.custom_namespaces_per_service

    content {
      service    = custom_namespaces_per_service.key
      namespaces = custom_namespaces_per_service.value
    }
  }

  dynamic "resource_filter_rules" {
    for_each = var.resource_filter_rules

    content {
      filter_source = resource_filter_rules.value
    }
  }

  # Assign the role first, so the integration can read metrics from its first poll.
  depends_on = [azurerm_role_assignment.this]
}

resource "azurerm_role_assignment" "this" {
  for_each = var.monitoring_role_assignment == null ? toset([]) : var.subscriptions

  scope                = "/subscriptions/${each.value}"
  role_definition_name = var.monitoring_role_assignment.role_definition_name
  principal_id         = var.monitoring_role_assignment.principal_object_id
  principal_type       = "ServicePrincipal"
}
