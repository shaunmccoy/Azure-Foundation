resource "azurerm_resource_group" "this" {
  name     = var.name
  location = var.location
  tags     = var.tags
}

resource "azurerm_role_assignment" "this" {
  for_each = var.role_assignments

  scope                = azurerm_resource_group.this.id
  role_definition_name = each.value.role_definition_name
  principal_id         = each.value.principal_id
  principal_type       = each.value.principal_type
}

resource "azurerm_management_lock" "this" {
  count = var.lock_level == null ? 0 : 1

  name       = "${var.name}-${var.lock_level == "ReadOnly" ? "READ-ONLY" : "DO-NOT-DELETE"}"
  scope      = azurerm_resource_group.this.id
  lock_level = var.lock_level
  notes      = "Managed by Terraform. Remove through Terraform, not the portal."
}
