# $ native to module
variable "networking" {
  description = "All details required to import existing virtual network & subnets"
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

  validation {
    condition     = var.networking.subnet_master != var.networking.subnet_worker
    error_message = "The master and worker subnets must be in different subnets."
  }

  validation {
    condition = (
      var.networking.service_cidr == null ||
      can(regex("^([0-9]{1,3}\\.){3}[0-9]{1,3}/([0-9]|[1-2][0-9]|3[0-2])$", var.networking.service_cidr)) &&
      tonumber(split("/", var.networking.service_cidr)[1]) <= 22
    )
    error_message = "Service CIDR must be at least /22 or larger (smaller prefix number). Example: 172.30.0.0/16 or 192.168.0.0/22"
  }

  validation {
    condition = (
      var.networking.pod_cidr == null ||
      can(regex("^([0-9]{1,3}\\.){3}[0-9]{1,3}/([0-9]|[1-2][0-9]|3[0-2])$", var.networking.pod_cidr))
    )
    error_message = "Pod CIDR must be a valid CIDR notation. Example: 10.128.0.0/14"
  }

  validation {
    condition = (
      var.networking.service_cidr == null ||
      !can(regex("^100\\.(6[4-9]|[7-9][0-9]|1[0-1][0-9]|12[0-7])\\.", var.networking.service_cidr))
    )
    error_message = "Service CIDR cannot use the reserved CGNAT range (100.64.0.0/10). This range is used internally by OVN-Kubernetes."
  }

  validation {
    condition = (
      var.networking.pod_cidr == null ||
      !can(regex("^100\\.(6[4-9]|[7-9][0-9]|1[0-1][0-9]|12[0-7])\\.", var.networking.pod_cidr))
    )
    error_message = "Pod CIDR cannot use the reserved CGNAT range (100.64.0.0/10). This range is used internally by OVN-Kubernetes."
  }

  validation {
    condition = (
      var.networking.service_cidr == null ||
      !can(regex("^169\\.254\\.", var.networking.service_cidr))
    )
    error_message = "Service CIDR cannot use the link-local range (169.254.0.0/16). This range is reserved for masquerade subnet operations."
  }

  validation {
    condition = (
      var.networking.pod_cidr == null ||
      !can(regex("^169\\.254\\.", var.networking.pod_cidr))
    )
    error_message = "Pod CIDR cannot use the link-local range (169.254.0.0/16). This range is reserved for masquerade subnet operations."
  }
}

variable "cluster_version" {
  description = "The version of the ARO Cluster"
  type        = string
}

variable "profile" {
  description = "The profile for the master and worker nodes, including SKU sizing for master & worker nodes, node count & disk size."
  type = object({
    vm_size_master = optional(string)
    vm_size_worker = optional(string)
    node_count     = optional(number)
    disk_size_gb   = optional(number)
  })
}

#  $ for Resource Group Import
variable "sequence_number" {
  description = "The sequence number"
  type        = string
  default     = "01"
}

variable "environment" {
  description = "The environment"
  type        = string
}

variable "project_name" {
  description = "The project name"
  type        = string
}

variable "resource_group" {
  description = "The resource group"
  type = object({
    id       = string
    name     = string
    location = string
    tags     = map(string)
  })
}

variable "dns_zone_name" {
  description = "Optional existing private DNS zone for a custom cluster domain."
  type        = string
  default     = null
}

variable "dns_zone_rg_name" {
  description = "Resource group containing the optional private DNS zone."
  type        = string
  default     = null

  validation {
    condition     = (var.dns_zone_name == null) == (var.dns_zone_rg_name == null)
    error_message = "Provide both private DNS zone name and resource group, or omit both."
  }
}

variable "aro_resource_provider_principal_id" {
  type        = string
  description = "Tenant-local object ID of the ARO resource provider service principal. Required in service principal mode. Omit in managed identity mode."
  default     = null

  validation {
    condition = var.managed_identity == null ? (
      can(regex("^[[:xdigit:]]{8}(-[[:xdigit:]]{4}){3}-[[:xdigit:]]{12}$", var.aro_resource_provider_principal_id))
    ) : var.aro_resource_provider_principal_id == null
    error_message = "Supply the ARO resource provider object ID in service principal mode only."
  }
}

variable "managed_identity" {
  description = "Existing user-assigned managed identity resource IDs for the cluster and each platform operator. Omit to use a generated service principal."
  type = object({
    cluster_identity_id   = string
    platform_identity_ids = map(string)
  })
  default = null

  validation {
    condition = var.managed_identity == null ? true : try(alltrue([
      for id in concat([var.managed_identity.cluster_identity_id], values(var.managed_identity.platform_identity_ids)) :
      can(regex("(?i)^/subscriptions/[[:xdigit:]]{8}(-[[:xdigit:]]{4}){3}-[[:xdigit:]]{12}/resourceGroups/[^/[:space:]]+/providers/Microsoft.ManagedIdentity/userAssignedIdentities/[^/[:space:]]+$", id))
    ]), false)
    error_message = "Supply full Azure resource IDs for user-assigned managed identities."
  }

  validation {
    condition = var.managed_identity == null ? true : try(
      length(var.managed_identity.platform_identity_ids) > 0 &&
      alltrue([for name in keys(var.managed_identity.platform_identity_ids) : can(regex("^[a-z0-9]+(-[a-z0-9]+)*$", name))]) &&
      length(distinct([
        for id in concat([var.managed_identity.cluster_identity_id], values(var.managed_identity.platform_identity_ids)) : lower(id)
      ])) == length(var.managed_identity.platform_identity_ids) + 1,
      false
    )
    error_message = "Supply a nonempty operator map with distinct identities for the cluster and each operator."
  }

  validation {
    condition = var.managed_identity == null || !startswith(var.cluster_version, "4.19.") ? true : try(
      toset(keys(var.managed_identity.platform_identity_ids)) == toset([
        "aro-operator", "cloud-controller-manager", "cloud-network-config", "disk-csi-driver",
        "file-csi-driver", "image-registry", "ingress", "machine-api"
      ]),
      false
    )
    error_message = "OpenShift 4.19 requires all eight platform operator identities. See the managed identity example in the README."
  }
}

variable "argocd_principal_id" {
  description = "Optional Entra object ID of the Argo CD identity to grant Azure Reader on this cluster."
  type        = string
  default     = null

  validation {
    condition     = var.argocd_principal_id == null || can(regex("^[[:xdigit:]]{8}(-[[:xdigit:]]{4}){3}-[[:xdigit:]]{12}$", var.argocd_principal_id))
    error_message = "Supply the Argo CD identity's Entra object ID as a UUID."
  }
}

variable "api_server_visibility" {
  description = "API Server visibility - either 'Public' or 'Private'"
  type        = string
  default     = "Private"

  validation {
    condition     = contains(["Public", "Private"], var.api_server_visibility)
    error_message = "API server visibility must be either 'Public' or 'Private'."
  }
}

variable "ingress_visibility" {
  description = "Ingress visibility - either 'Public' or 'Private'"
  type        = string
  default     = "Private"

  validation {
    condition     = contains(["Public", "Private"], var.ingress_visibility)
    error_message = "Ingress visibility must be either 'Public' or 'Private'."
  }
}
