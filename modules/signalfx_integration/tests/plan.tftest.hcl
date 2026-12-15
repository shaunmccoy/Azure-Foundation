# Offline tests: no Azure or Splunk credentials needed. Run with `terraform test`.
mock_provider "azurerm" {}
mock_provider "signalfx" {}

variables {
  name          = "Azure - example"
  tenant_id     = "00000000-0000-0000-0000-000000000001"
  client_id     = "00000000-0000-0000-0000-000000000002"
  client_secret = "placeholder-not-a-real-secret"
  subscriptions = ["00000000-0000-0000-0000-000000000003", "00000000-0000-0000-0000-000000000004"]
  services      = ["microsoft.compute/virtualmachines", "microsoft.keyvault/vaults", "microsoft.storage/storageaccounts"]
}

run "defaults" {
  command = plan

  assert {
    condition     = signalfx_azure_integration.this.enabled && signalfx_azure_integration.this.poll_rate == 60
    error_message = "The integration should be enabled and poll every 60 seconds by default."
  }

  assert {
    condition     = length(signalfx_azure_integration.this.subscriptions) == 2 && length(signalfx_azure_integration.this.services) == 3
    error_message = "Subscriptions and services should be passed through."
  }

  assert {
    condition     = length(azurerm_role_assignment.this) == 0
    error_message = "No Azure role assignment unless monitoring_role_assignment is set."
  }
}

run "assigns_monitoring_reader_on_each_subscription" {
  command = plan

  variables {
    monitoring_role_assignment = {
      principal_object_id = "00000000-0000-0000-0000-000000000005"
    }
  }

  assert {
    condition     = length(azurerm_role_assignment.this) == 2
    error_message = "One role assignment per monitored subscription."
  }

  assert {
    condition = alltrue([
      for id, assignment in azurerm_role_assignment.this :
      assignment.scope == "/subscriptions/${id}" && assignment.role_definition_name == "Monitoring Reader"
    ])
    error_message = "Each assignment should be Monitoring Reader at subscription scope, nothing wider."
  }
}

run "filters_and_custom_namespaces" {
  command = plan

  variables {
    resource_filter_rules = ["filter('azure_tag_environment', 'production')"]
    custom_namespaces_per_service = {
      "microsoft.compute/virtualmachines" = ["example/namespace"]
    }
  }

  assert {
    condition     = signalfx_azure_integration.this.resource_filter_rules[0].filter_source == "filter('azure_tag_environment', 'production')"
    error_message = "Each resource filter rule should become one resource_filter_rules block."
  }

  assert {
    condition     = length(signalfx_azure_integration.this.custom_namespaces_per_service) == 1
    error_message = "Each custom_namespaces_per_service key should become one block."
  }
}

run "rejects_poll_rate_out_of_range" {
  command = plan

  variables {
    poll_rate = 30
  }

  expect_failures = [var.poll_rate]
}

run "rejects_subscription_resource_ids" {
  command = plan

  variables {
    subscriptions = ["/subscriptions/00000000-0000-0000-0000-000000000003"]
  }

  expect_failures = [var.subscriptions]
}

run "rejects_empty_subscriptions" {
  command = plan

  variables {
    subscriptions = []
  }

  expect_failures = [var.subscriptions]
}

run "rejects_unknown_environment" {
  command = plan

  variables {
    environment = "azure_china"
  }

  expect_failures = [var.environment]
}
