output "cluster_id" {
  description = "Azure resource ID of the ARO cluster."
  value       = azurerm_redhat_openshift_cluster.aro.id
}

output "azurerm_redhat_openshift_cluster" {
  value = {
    api_ip_address    = azurerm_redhat_openshift_cluster.aro.api_server_profile[0].ip_address
    api_url           = azurerm_redhat_openshift_cluster.aro.api_server_profile[0].url
    ingress_ip_adress = azurerm_redhat_openshift_cluster.aro.ingress_profile[0].ip_address
    ingress_name      = azurerm_redhat_openshift_cluster.aro.ingress_profile[0].name
  }

}

output "console_url" {
  value = azurerm_redhat_openshift_cluster.aro.console_url
}
