# Azure AD Application for ARO
resource "azuread_application" "aro" {
  count        = var.managed_identity == null ? 1 : 0
  display_name = local.cluster_spn_name
}

# Service Principal for ARO
resource "azuread_service_principal" "aro" {
  count     = var.managed_identity == null ? 1 : 0
  client_id = azuread_application.aro[0].client_id
}

# Service Principal Password for ARO
resource "azuread_service_principal_password" "aro" {
  count                = var.managed_identity == null ? 1 : 0
  service_principal_id = azuread_service_principal.aro[0].id

  # Automatically rotate the password every 2 years
  rotate_when_changed = {
    rotation = time_rotating.aro_spn_rotation[0].id
  }
}

# Time-based rotation trigger - rotates every 2 years
resource "time_rotating" "aro_spn_rotation" {
  count          = var.managed_identity == null ? 1 : 0
  rotation_years = 2
}

moved {
  from = azuread_application.aro
  to   = azuread_application.aro[0]
}

moved {
  from = azuread_service_principal.aro
  to   = azuread_service_principal.aro[0]
}

moved {
  from = azuread_service_principal_password.aro
  to   = azuread_service_principal_password.aro[0]
}

moved {
  from = time_rotating.aro_spn_rotation
  to   = time_rotating.aro_spn_rotation[0]
}
