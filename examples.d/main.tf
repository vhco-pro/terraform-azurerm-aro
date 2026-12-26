module "resource_group" {
  source      = "git::https://github.com/vhco-pro/terraform-azurerm-resource-group.git?ref=v0.1.0"
  project     = "example-aro"
  environment = "development"
  location    = "westeurope"
  owner       = "example-team"
}

module "aro" {
  source                             = "../"
  cluster_version                    = var.cluster_version
  environment                        = "development"
  project_name                       = "example"
  networking                         = var.networking
  resource_group                     = module.resource_group.resource_group
  aro_resource_provider_principal_id = var.aro_resource_provider_principal_id
  profile                            = {}
  dns_zone_name                      = var.dns_zone_name
  dns_zone_rg_name                   = var.dns_zone_rg_name
}
