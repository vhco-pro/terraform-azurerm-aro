data "azuread_service_principal" "redhatopenshift" {
  count     = var.managed_identity == null ? 1 : 0
  object_id = var.aro_resource_provider_principal_id
}

# -- Network --
data "azurerm_virtual_network" "azurerm_virtual_network_aro" {
  name                = var.networking.virtual_network_name
  resource_group_name = var.networking.resource_group_name
}

data "azurerm_subnet" "subnet_main" {
  name                 = var.networking.subnet_master
  resource_group_name  = var.networking.resource_group_name
  virtual_network_name = var.networking.virtual_network_name
}

data "azurerm_subnet" "subnet_worker" {
  name                 = var.networking.subnet_worker
  resource_group_name  = var.networking.resource_group_name
  virtual_network_name = var.networking.virtual_network_name
}

data "azurerm_route_table" "azurerm_route_table_aro_master" {
  name                = var.networking.virtual_network_route_table_master
  resource_group_name = var.networking.resource_group_name
}

data "azurerm_route_table" "azurerm_route_table_aro_worker" {
  name                = var.networking.virtual_network_route_table_worker
  resource_group_name = var.networking.resource_group_name
}
