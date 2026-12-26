locals {
  # $ native to module
  cluster_name        = "aro-${var.project_name}-${local.environment_short[var.environment]}-${local.location_short[var.resource_group.location]}-${var.sequence_number}"
  cluster_domain_name = var.dns_zone_name == null ? local.cluster_name : "${local.cluster_name}.${var.dns_zone_name}"
  cluster_spn_name    = "${local.cluster_name}-spn"

  #  $ for Resource Group Import
  location_short = {
    westeurope  = "we"
    northeurope = "ne"
  }
  environment_short = {
    acceptance  = "acc"
    development = "dev"
    integration = "int"
    production  = "prd"
  }

}
