# Role Assignments for Virtual Network
resource "azurerm_role_assignment" "role_network_aro_spn" {
  count                = var.managed_identity == null ? 1 : 0
  scope                = data.azurerm_virtual_network.azurerm_virtual_network_aro.id
  role_definition_name = "Network Contributor"
  principal_id         = azuread_service_principal.aro[0].object_id
}

resource "azurerm_role_assignment" "role_network_managed_spn" {
  count                = var.managed_identity == null ? 1 : 0
  scope                = data.azurerm_virtual_network.azurerm_virtual_network_aro.id
  role_definition_name = "Network Contributor"
  principal_id         = data.azuread_service_principal.redhatopenshift[0].object_id
}

# Role Assignments for Master Route Table
resource "azurerm_role_assignment" "role_network_route_master_aro_spn" {
  count                = var.managed_identity == null ? 1 : 0
  scope                = data.azurerm_route_table.azurerm_route_table_aro_master.id
  role_definition_name = "Network Contributor"
  principal_id         = azuread_service_principal.aro[0].object_id
}

resource "azurerm_role_assignment" "role_network_route_master_managed_spn" {
  count                = var.managed_identity == null ? 1 : 0
  scope                = data.azurerm_route_table.azurerm_route_table_aro_master.id
  role_definition_name = "Network Contributor"
  principal_id         = data.azuread_service_principal.redhatopenshift[0].object_id
}

# Role Assignments for Worker Route Table
resource "azurerm_role_assignment" "role_network_route_worker_aro_spn" {
  count                = var.managed_identity == null ? 1 : 0
  scope                = data.azurerm_route_table.azurerm_route_table_aro_worker.id
  role_definition_name = "Network Contributor"
  principal_id         = azuread_service_principal.aro[0].object_id
}

resource "azurerm_role_assignment" "role_network_route_worker_managed_spn" {
  count                = var.managed_identity == null ? 1 : 0
  scope                = data.azurerm_route_table.azurerm_route_table_aro_worker.id
  role_definition_name = "Network Contributor"
  principal_id         = data.azuread_service_principal.redhatopenshift[0].object_id
}

resource "azurerm_role_assignment" "argocd_reader" {
  count                = var.argocd_principal_id == null ? 0 : 1
  scope                = azurerm_redhat_openshift_cluster.aro.id
  role_definition_name = "Reader"
  principal_id         = var.argocd_principal_id
}

moved {
  from = azurerm_role_assignment.role_network_aro_spn
  to   = azurerm_role_assignment.role_network_aro_spn[0]
}

moved {
  from = azurerm_role_assignment.role_network_managed_spn
  to   = azurerm_role_assignment.role_network_managed_spn[0]
}

moved {
  from = azurerm_role_assignment.role_network_route_master_aro_spn
  to   = azurerm_role_assignment.role_network_route_master_aro_spn[0]
}

moved {
  from = azurerm_role_assignment.role_network_route_master_managed_spn
  to   = azurerm_role_assignment.role_network_route_master_managed_spn[0]
}

moved {
  from = azurerm_role_assignment.role_network_route_worker_aro_spn
  to   = azurerm_role_assignment.role_network_route_worker_aro_spn[0]
}

moved {
  from = azurerm_role_assignment.role_network_route_worker_managed_spn
  to   = azurerm_role_assignment.role_network_route_worker_managed_spn[0]
}
