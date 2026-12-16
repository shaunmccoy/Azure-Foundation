locals {
  client_secret_name = var.client_secret == null ? null : coalesce(
    var.client_secret.secret_name,
    "${trim(replace(lower(var.name), "/[^0-9a-z]+/", "-"), "-")}-client-secret"
  )
}

resource "azuread_application" "this" {
  display_name     = var.name
  notes            = var.description
  owners           = length(var.owners) == 0 ? null : var.owners
  sign_in_audience = "AzureADMyOrg"
}

resource "azuread_service_principal" "this" {
  client_id = azuread_application.this.client_id
  notes     = var.description
  owners    = length(var.owners) == 0 ? null : var.owners
}

resource "azuread_application_federated_identity_credential" "this" {
  for_each = var.federated_identity_credentials

  application_id = azuread_application.this.id
  display_name   = each.key
  description    = each.value.description
  issuer         = each.value.issuer
  subject        = each.value.subject
  audiences      = each.value.audiences
}

resource "azurerm_role_assignment" "this" {
  for_each = var.role_assignments

  scope                = each.value.scope
  role_definition_name = each.value.role_definition_name
  description          = each.value.description
  principal_id         = azuread_service_principal.this.object_id
  principal_type       = "ServicePrincipal"

  # A new service principal takes a moment to replicate; this stops the first apply failing on it.
  skip_service_principal_aad_check = true
}

# Recreated once rotation_days have passed, which replaces the secret on the next apply.
resource "time_rotating" "client_secret" {
  count = var.client_secret == null ? 0 : 1

  rotation_days = var.client_secret.rotation_days
}

resource "azuread_application_password" "this" {
  count = var.client_secret == null ? 0 : 1

  application_id = azuread_application.this.id
  display_name   = "terraform-managed"
  end_date       = timeadd(time_rotating.client_secret[0].rfc3339, "${var.client_secret.expiry_days * 24}h")

  rotate_when_changed = {
    issued = time_rotating.client_secret[0].id
  }

  lifecycle {
    # The new secret exists before the old one is removed, so rotation has no gap.
    create_before_destroy = true
  }
}

resource "azurerm_key_vault_secret" "client_secret" {
  count = var.client_secret == null ? 0 : 1

  name            = local.client_secret_name
  key_vault_id    = var.client_secret.key_vault_id
  value           = azuread_application_password.this[0].value
  content_type    = "Entra ID client secret"
  expiration_date = azuread_application_password.this[0].end_date
  tags            = var.tags
}
