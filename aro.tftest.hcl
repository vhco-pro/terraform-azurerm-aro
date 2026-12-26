mock_provider "azurerm" {
  mock_data "azurerm_private_dns_zone" {
    defaults = { id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/example-dns-rg/providers/Microsoft.Network/privateDnsZones/example.invalid" }
  }
  mock_data "azurerm_virtual_network" {
    defaults = { id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/example-rg/providers/Microsoft.Network/virtualNetworks/example-vnet" }
  }
  mock_data "azurerm_subnet" {
    defaults = { id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/example-rg/providers/Microsoft.Network/virtualNetworks/example-vnet/subnets/example-subnet" }
  }
  mock_data "azurerm_route_table" {
    defaults = { id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/example-rg/providers/Microsoft.Network/routeTables/example-route-table" }
  }
}
mock_provider "azuread" {
  mock_resource "azuread_application" {
    defaults = { client_id = "00000000-0000-0000-0000-000000000004" }
  }
  mock_resource "azuread_service_principal" {
    defaults = {
      id        = "/servicePrincipals/00000000-0000-0000-0000-000000000005"
      object_id = "00000000-0000-0000-0000-000000000005"
    }
  }
}
mock_provider "time" {}

variables {
  cluster_version                    = "4.19.0"
  environment                        = "development"
  project_name                       = "example"
  aro_resource_provider_principal_id = "00000000-0000-0000-0000-000000000003"
  resource_group = {
    id       = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/example-rg"
    name     = "example-rg"
    location = "westeurope"
    tags     = {}
  }
  networking = {
    subnet_master                      = "master"
    subnet_worker                      = "worker"
    resource_group_name                = "example-rg"
    virtual_network_name               = "example-vnet"
    virtual_network_route_table_master = "master-routes"
    virtual_network_route_table_worker = "worker-routes"
  }
  profile = {}
}

run "private_defaults" {
  command = plan
  assert {
    condition     = length(azurerm_redhat_openshift_cluster.aro.service_principal) == 1 && length(azurerm_redhat_openshift_cluster.aro.identity) == 0 && length(azurerm_redhat_openshift_cluster.aro.platform_workload_identity_profile) == 0
    error_message = "The default cluster must use the generated service principal."
  }
  assert {
    condition     = length(azurerm_role_assignment.argocd_reader) == 0
    error_message = "Argo CD access must be opt-in."
  }
  assert {
    condition     = azurerm_redhat_openshift_cluster.aro.api_server_profile[0].visibility == "Private" && azurerm_redhat_openshift_cluster.aro.ingress_profile[0].visibility == "Private"
    error_message = "API and ingress must be private by default."
  }
  assert {
    condition     = azurerm_redhat_openshift_cluster.aro.cluster_profile[0].domain == "aro-example-dev-we-01" && length(azurerm_private_dns_a_record.aro_api_private_dns_a_record) == 0
    error_message = "The default domain must use the generated prefix and omit custom DNS records."
  }
}

run "custom_dns" {
  command = plan
  variables {
    dns_zone_name    = "example.invalid"
    dns_zone_rg_name = "example-dns-rg"
  }
  assert {
    condition     = azurerm_redhat_openshift_cluster.aro.cluster_profile[0].domain == "aro-example-dev-we-01.example.invalid" && length(azurerm_private_dns_a_record.aro_api_private_dns_a_record) == 1 && length(azurerm_private_dns_a_record.aro_ingress_private_dns_a_record) == 1
    error_message = "Caller-owned DNS configuration must determine the domain and both A records."
  }
}

run "managed_identity" {
  command = plan
  variables {
    aro_resource_provider_principal_id = null
    managed_identity = {
      cluster_identity_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/example-rg/providers/Microsoft.ManagedIdentity/userAssignedIdentities/cluster"
      platform_identity_ids = {
        for name in ["aro-operator", "cloud-controller-manager", "cloud-network-config", "disk-csi-driver", "file-csi-driver", "image-registry", "ingress", "machine-api"] :
        name => "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/example-rg/providers/Microsoft.ManagedIdentity/userAssignedIdentities/${name}"
      }
    }
  }
  assert {
    condition     = length(azurerm_redhat_openshift_cluster.aro.service_principal) == 0 && length(azuread_application.aro) == 0 && length(azuread_service_principal.aro) == 0 && length(azuread_service_principal_password.aro) == 0 && length(time_rotating.aro_spn_rotation) == 0
    error_message = "Managed identity must omit the service principal and password lifecycle."
  }
  assert {
    condition     = length(data.azuread_service_principal.redhatopenshift) == 0 && length(azurerm_role_assignment.role_network_aro_spn) == 0 && length(azurerm_role_assignment.role_network_managed_spn) == 0 && length(azurerm_role_assignment.role_network_route_master_aro_spn) == 0 && length(azurerm_role_assignment.role_network_route_master_managed_spn) == 0 && length(azurerm_role_assignment.role_network_route_worker_aro_spn) == 0 && length(azurerm_role_assignment.role_network_route_worker_managed_spn) == 0
    error_message = "Managed identity uses the caller's role assignments."
  }
  assert {
    condition     = azurerm_redhat_openshift_cluster.aro.identity[0].type == "UserAssigned" && one(azurerm_redhat_openshift_cluster.aro.identity[0].identity_ids) == var.managed_identity.cluster_identity_id
    error_message = "The cluster must use the supplied user-assigned identity."
  }
  assert {
    condition = tomap({
      for identity in azurerm_redhat_openshift_cluster.aro.platform_workload_identity_profile[0].platform_workload_identity :
      identity.name => identity.identity_id
    }) == tomap(var.managed_identity.platform_identity_ids)
    error_message = "Every operator must use its assigned identity."
  }
}

run "argocd_reader" {
  # The cluster ID is computed, so resolve it with the mocked provider.
  command = apply
  variables {
    argocd_principal_id = "00000000-0000-0000-0000-000000000006"
  }
  override_resource {
    target = azurerm_redhat_openshift_cluster.aro
    values = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/example-rg/providers/Microsoft.RedHatOpenShift/openShiftClusters/aro-example-dev-we-01"
    }
  }
  assert {
    condition     = azurerm_role_assignment.argocd_reader[0].role_definition_name == "Reader" && azurerm_role_assignment.argocd_reader[0].principal_id == var.argocd_principal_id && azurerm_role_assignment.argocd_reader[0].scope == output.cluster_id && output.cluster_id == "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/example-rg/providers/Microsoft.RedHatOpenShift/openShiftClusters/aro-example-dev-we-01"
    error_message = "Argo CD must receive Reader only on the cluster."
  }
}

run "missing_service_principal" {
  command = plan
  variables {
    aro_resource_provider_principal_id = null
  }
  expect_failures = [var.aro_resource_provider_principal_id]
}

run "incomplete_operator_set" {
  command = plan
  variables {
    aro_resource_provider_principal_id = null
    managed_identity = {
      cluster_identity_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/example-rg/providers/Microsoft.ManagedIdentity/userAssignedIdentities/cluster"
      platform_identity_ids = {
        "aro-operator" = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/example-rg/providers/Microsoft.ManagedIdentity/userAssignedIdentities/aro-operator"
      }
    }
  }
  expect_failures = [var.managed_identity]
}

run "invalid_argocd_principal" {
  command = plan
  variables {
    argocd_principal_id = "not-an-object-id"
  }
  expect_failures = [var.argocd_principal_id]
}

run "mixed_identity_modes" {
  command = plan
  variables {
    managed_identity = {
      cluster_identity_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/example-rg/providers/Microsoft.ManagedIdentity/userAssignedIdentities/cluster"
      platform_identity_ids = {
        for name in ["aro-operator", "cloud-controller-manager", "cloud-network-config", "disk-csi-driver", "file-csi-driver", "image-registry", "ingress", "machine-api"] :
        name => "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/example-rg/providers/Microsoft.ManagedIdentity/userAssignedIdentities/${name}"
      }
    }
  }
  expect_failures = [var.aro_resource_provider_principal_id]
}

run "reused_identity" {
  command = plan
  variables {
    aro_resource_provider_principal_id = null
    cluster_version                    = "4.20.0"
    managed_identity = {
      cluster_identity_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/example-rg/providers/Microsoft.ManagedIdentity/userAssignedIdentities/cluster"
      platform_identity_ids = {
        "aro-operator" = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/example-rg/providers/Microsoft.ManagedIdentity/userAssignedIdentities/CLUSTER"
      }
    }
  }
  expect_failures = [var.managed_identity]
}
