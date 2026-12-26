# Azure Red Hat OpenShift Cluster
resource "azurerm_redhat_openshift_cluster" "aro" {
  name                = local.cluster_name
  location            = var.resource_group.location
  resource_group_name = var.resource_group.name
  tags = merge(var.resource_group.tags, {
    managed-by = "terraform"
  })

  lifecycle {
    ignore_changes = [
      cluster_profile
    ]
  }

  cluster_profile {
    domain  = local.cluster_domain_name
    version = var.cluster_version
  }

  network_profile {
    pod_cidr     = coalesce(var.networking.pod_cidr, "10.128.0.0/14")
    service_cidr = coalesce(var.networking.service_cidr, "172.30.0.0/16")
  }

  main_profile {
    vm_size   = coalesce(var.profile.vm_size_master, "Standard_E8s_v5")
    subnet_id = data.azurerm_subnet.subnet_main.id
  }

  api_server_profile {
    visibility = var.api_server_visibility
  }

  ingress_profile {
    visibility = var.ingress_visibility
  }

  worker_profile {
    vm_size      = coalesce(var.profile.vm_size_worker, "Standard_E4s_v5")
    disk_size_gb = coalesce(var.profile.disk_size_gb, 128)
    node_count   = coalesce(var.profile.node_count, 3)
    subnet_id    = data.azurerm_subnet.subnet_worker.id
  }

  dynamic "service_principal" {
    for_each = var.managed_identity == null ? [1] : []
    content {
      client_id     = azuread_service_principal.aro[0].client_id
      client_secret = azuread_service_principal_password.aro[0].value
    }
  }

  dynamic "identity" {
    for_each = var.managed_identity[*]
    content {
      type         = "UserAssigned"
      identity_ids = [identity.value.cluster_identity_id]
    }
  }

  dynamic "platform_workload_identity_profile" {
    for_each = var.managed_identity[*]
    content {
      dynamic "platform_workload_identity" {
        for_each = platform_workload_identity_profile.value.platform_identity_ids
        content {
          name        = platform_workload_identity.key
          identity_id = platform_workload_identity.value
        }
      }
    }
  }

  depends_on = [
    azurerm_role_assignment.role_network_aro_spn,
    azurerm_role_assignment.role_network_managed_spn,
    azurerm_role_assignment.role_network_route_master_aro_spn,
    azurerm_role_assignment.role_network_route_master_managed_spn,
    azurerm_role_assignment.role_network_route_worker_aro_spn,
    azurerm_role_assignment.role_network_route_worker_managed_spn
  ]
}
