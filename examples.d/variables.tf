variable "subscription_id" {
  type        = string
  description = "Azure subscription ID."
}
variable "cluster_version" {
  type        = string
  description = "OpenShift version currently supported in the Azure region."
}
variable "aro_resource_provider_principal_id" {
  type        = string
  description = "Tenant-local object ID of the Azure Red Hat OpenShift resource provider service principal."
}
variable "networking" {
  type = object({
    subnet_master                      = string
    subnet_worker                      = string
    resource_group_name                = string
    virtual_network_name               = string
    virtual_network_route_table_master = string
    virtual_network_route_table_worker = string
    service_cidr                       = optional(string)
    pod_cidr                           = optional(string)
  })
  description = "Existing virtual network, dedicated subnets and route tables."
}
variable "dns_zone_name" {
  type    = string
  default = null
}
variable "dns_zone_rg_name" {
  type    = string
  default = null
}
