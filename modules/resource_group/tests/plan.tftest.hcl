# Offline tests: no Azure credentials needed. Run with `terraform test`.
mock_provider "azurerm" {
  mock_resource "azurerm_resource_group" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/example-rg"
    }
  }
}

variables {
  name     = "example-rg"
  location = "centralus"
  tags = {
    Environment = "Sandbox"
  }
}

run "defaults" {
  command = plan

  assert {
    condition     = azurerm_resource_group.this.name == "example-rg" && azurerm_resource_group.this.tags["Environment"] == "Sandbox"
    error_message = "The group should take the caller's name and tags unchanged."
  }

  assert {
    condition     = length(azurerm_management_lock.this) == 0 && length(azurerm_role_assignment.this) == 0
    error_message = "No lock and no role assignments unless asked for."
  }
}

run "delete_lock_and_rbac" {
  command = plan

  variables {
    lock_level = "CanNotDelete"
    role_assignments = {
      app_team_contributor = {
        principal_id         = "00000000-0000-0000-0000-000000000011"
        role_definition_name = "Contributor"
        principal_type       = "Group"
      }
    }
  }

  assert {
    condition     = azurerm_management_lock.this[0].lock_level == "CanNotDelete" && azurerm_management_lock.this[0].name == "example-rg-DO-NOT-DELETE"
    error_message = "lock_level should create a CanNotDelete lock named after the group."
  }

  assert {
    condition     = azurerm_role_assignment.this["app_team_contributor"].role_definition_name == "Contributor"
    error_message = "Each role_assignments entry should become one role assignment on the group."
  }
}

run "rejects_unknown_lock_level" {
  command = plan

  variables {
    lock_level = "Delete"
  }

  expect_failures = [var.lock_level]
}

run "rejects_name_ending_with_period" {
  command = plan

  variables {
    name = "example-rg."
  }

  expect_failures = [var.name]
}
