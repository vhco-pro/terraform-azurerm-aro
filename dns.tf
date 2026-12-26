data "azurerm_private_dns_zone" "azurerm_private_dns" {
  count               = var.dns_zone_name == null ? 0 : 1
  name                = var.dns_zone_name
  resource_group_name = var.dns_zone_rg_name
}

resource "azurerm_private_dns_a_record" "aro_api_private_dns_a_record" {
  count = var.dns_zone_name == null ? 0 : 1
  depends_on = [
    azurerm_redhat_openshift_cluster.aro
  ]
  name                = "api.${local.cluster_name}"
  private_dns_zone_id = data.azurerm_private_dns_zone.azurerm_private_dns[0].id
  ttl                 = 300
  records             = [azurerm_redhat_openshift_cluster.aro.api_server_profile[0].ip_address]
}

resource "azurerm_private_dns_a_record" "aro_ingress_private_dns_a_record" {
  count = var.dns_zone_name == null ? 0 : 1
  depends_on = [
    azurerm_redhat_openshift_cluster.aro
  ]
  name                = "*.apps.${local.cluster_name}"
  private_dns_zone_id = data.azurerm_private_dns_zone.azurerm_private_dns[0].id
  ttl                 = 300
  records             = [azurerm_redhat_openshift_cluster.aro.ingress_profile[0].ip_address]
}
