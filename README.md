# Azure Red Hat OpenShift (ARO)

Deploy a private Azure Red Hat OpenShift cluster in an existing virtual network with separate control-plane and worker subnets and route tables.

## Architecture

![ARO uses existing control-plane and worker subnets. Choose the generated service principal or supply managed identities. The module can create DNS records in a private zone. Argo CD connects to the OpenShift API with a service account.](docs/architecture/architecture.svg)

[Editable diagram](docs/architecture/architecture.drawio) · [Source references](docs/architecture/brief.md) · [Networking and role assignments](docs/architecture.md)

## Usage

See [examples.d](examples.d/) for a deployable service principal example. Set the subscription, supported cluster version and network details. Supply a private DNS zone name and resource group together to create custom API and ingress records. Omitting both leaves the Azure-managed DNS prefix. See [architecture](docs/architecture.md) and Microsoft's [ARO networking requirements](https://learn.microsoft.com/en-us/azure/openshift/concepts-networking).

The API and ingress are private by default. Choose non-overlapping pod and service CIDRs and confirm the available OpenShift version before deployment.

## Features

| Decision | Module behavior |
| --- | --- |
| Network | Reads the existing VNet, two subnets and their route tables. The pod and service CIDRs default to `10.128.0.0/14` and `172.30.0.0/16`. |
| Compute | Configures the control plane and worker profiles separately. The default worker pool has three nodes with 128 GiB disks. |
| Visibility | The API and ingress are private by default. Change either visibility independently. |
| DNS | Supply both zone inputs for `api.<cluster>` and `*.apps.<cluster>` A records in the existing private zone. |
| Identity | Choose the generated service principal or supply managed identities and their role grants. |

## Cluster identity

**Service principal (default).** Supply `aro_resource_provider_principal_id` with the tenant-local Entra object ID of the ARO resource provider. The module creates a cluster-specific service principal, its password and the network role assignments. Protect state because it contains the password. Verify credential rotation with ARO after an Entra password change.

**Managed identity.** Omit `aro_resource_provider_principal_id` and pass the existing user-assigned managed identity resource IDs. Before deploying, create the identities and grant the [required roles](https://learn.microsoft.com/azure/openshift/howto-create-openshift-cluster) to the cluster, operators and ARO resource provider. Include both route tables in the network permissions. If Terraform creates those grants, make the cluster module depend on them.

For OpenShift 4.19, the module checks for these eight operators. Check the [operator requirements](https://learn.microsoft.com/azure/openshift/howto-understand-managed-identities) for the version you deploy.

```hcl
# Inside the module "aro" block
managed_identity = {
  cluster_identity_id = azurerm_user_assigned_identity.cluster.id
  platform_identity_ids = {
    for name in [
      "aro-operator", "cloud-controller-manager", "cloud-network-config", "disk-csi-driver",
      "file-csi-driver", "image-registry", "ingress", "machine-api"
    ] : name => azurerm_user_assigned_identity.operator[name].id
  }
}
```

**Existing clusters.** Keep the current identity mode when upgrading. The module moves existing service principal resources to indexed addresses. AzureRM replaces the cluster when switching between service principal and managed identity modes. Review the plan before applying.

## Argo CD

The optional `argocd_principal_id` grants Azure Reader on the cluster resource. To sync applications, Argo CD needs a separate OpenShift service account, Kubernetes RBAC and network access to the API.

Choose one owner for the cluster Secret. [Terraform](examples.d/onboarding/automated/) writes it directly to the management cluster. [External Secrets Operator](examples.d/onboarding/declarative/) reconciles it from Key Vault. See the [onboarding guide](examples.d/onboarding/README.md) for permissions, credentials and rotation.

## Verification

Run `scripts/verify.sh` with the specified tool versions. Terraform and OpenTofu mocks cover both identity modes, the optional Argo CD grant, private defaults and custom DNS. Floci AZ does not implement the ARO cluster provider API. Cluster provisioning, identity permissions, credential rotation and DNS behavior require real Azure integration testing.

## License

[Apache-2.0](LICENSE) · [Source and releases](https://github.com/vhco-pro/terraform-azurerm-aro)

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.9.0 |
| <a name="requirement_azuread"></a> [azuread](#requirement\_azuread) | ~> 3.0 |
| <a name="requirement_azurerm"></a> [azurerm](#requirement\_azurerm) | ~> 5.2 |
| <a name="requirement_time"></a> [time](#requirement\_time) | ~> 0.13 |

## Providers

| Name | Version |
| ---- | ------- |
| <a name="provider_azuread"></a> [azuread](#provider\_azuread) | ~> 3.0 |
| <a name="provider_azurerm"></a> [azurerm](#provider\_azurerm) | ~> 5.2 |
| <a name="provider_time"></a> [time](#provider\_time) | ~> 0.13 |

## Modules

No modules.

## Resources

| Name | Type |
| ---- | ---- |
| [azuread_application.aro](https://registry.terraform.io/providers/hashicorp/azuread/latest/docs/resources/application) | resource |
| [azuread_service_principal.aro](https://registry.terraform.io/providers/hashicorp/azuread/latest/docs/resources/service_principal) | resource |
| [azuread_service_principal_password.aro](https://registry.terraform.io/providers/hashicorp/azuread/latest/docs/resources/service_principal_password) | resource |
| [azurerm_private_dns_a_record.aro_api_private_dns_a_record](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/private_dns_a_record) | resource |
| [azurerm_private_dns_a_record.aro_ingress_private_dns_a_record](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/private_dns_a_record) | resource |
| [azurerm_redhat_openshift_cluster.aro](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/redhat_openshift_cluster) | resource |
| [azurerm_role_assignment.argocd_reader](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/role_assignment) | resource |
| [azurerm_role_assignment.role_network_aro_spn](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/role_assignment) | resource |
| [azurerm_role_assignment.role_network_managed_spn](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/role_assignment) | resource |
| [azurerm_role_assignment.role_network_route_master_aro_spn](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/role_assignment) | resource |
| [azurerm_role_assignment.role_network_route_master_managed_spn](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/role_assignment) | resource |
| [azurerm_role_assignment.role_network_route_worker_aro_spn](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/role_assignment) | resource |
| [azurerm_role_assignment.role_network_route_worker_managed_spn](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/role_assignment) | resource |
| [time_rotating.aro_spn_rotation](https://registry.terraform.io/providers/hashicorp/time/latest/docs/resources/rotating) | resource |
| [azuread_service_principal.redhatopenshift](https://registry.terraform.io/providers/hashicorp/azuread/latest/docs/data-sources/service_principal) | data source |
| [azurerm_private_dns_zone.azurerm_private_dns](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/data-sources/private_dns_zone) | data source |
| [azurerm_route_table.azurerm_route_table_aro_master](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/data-sources/route_table) | data source |
| [azurerm_route_table.azurerm_route_table_aro_worker](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/data-sources/route_table) | data source |
| [azurerm_subnet.subnet_main](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/data-sources/subnet) | data source |
| [azurerm_subnet.subnet_worker](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/data-sources/subnet) | data source |
| [azurerm_virtual_network.azurerm_virtual_network_aro](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/data-sources/virtual_network) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_api_server_visibility"></a> [api\_server\_visibility](#input\_api\_server\_visibility) | API Server visibility - either 'Public' or 'Private' | `string` | `"Private"` | no |
| <a name="input_argocd_principal_id"></a> [argocd\_principal\_id](#input\_argocd\_principal\_id) | Optional Entra object ID of the Argo CD identity to grant Azure Reader on this cluster. | `string` | `null` | no |
| <a name="input_aro_resource_provider_principal_id"></a> [aro\_resource\_provider\_principal\_id](#input\_aro\_resource\_provider\_principal\_id) | Tenant-local object ID of the ARO resource provider service principal. Required in service principal mode. Omit in managed identity mode. | `string` | `null` | no |
| <a name="input_cluster_version"></a> [cluster\_version](#input\_cluster\_version) | The version of the ARO Cluster | `string` | n/a | yes |
| <a name="input_dns_zone_name"></a> [dns\_zone\_name](#input\_dns\_zone\_name) | Optional existing private DNS zone for a custom cluster domain. | `string` | `null` | no |
| <a name="input_dns_zone_rg_name"></a> [dns\_zone\_rg\_name](#input\_dns\_zone\_rg\_name) | Resource group containing the optional private DNS zone. | `string` | `null` | no |
| <a name="input_environment"></a> [environment](#input\_environment) | The environment | `string` | n/a | yes |
| <a name="input_ingress_visibility"></a> [ingress\_visibility](#input\_ingress\_visibility) | Ingress visibility - either 'Public' or 'Private' | `string` | `"Private"` | no |
| <a name="input_managed_identity"></a> [managed\_identity](#input\_managed\_identity) | Existing user-assigned managed identity resource IDs for the cluster and each platform operator. Omit to use a generated service principal. | <pre>object({<br/>    cluster_identity_id   = string<br/>    platform_identity_ids = map(string)<br/>  })</pre> | `null` | no |
| <a name="input_networking"></a> [networking](#input\_networking) | All details required to import existing virtual network & subnets | <pre>object({<br/>    subnet_master                      = string<br/>    subnet_worker                      = string<br/>    resource_group_name                = string<br/>    virtual_network_name               = string<br/>    virtual_network_route_table_master = string<br/>    virtual_network_route_table_worker = string<br/>    service_cidr                       = optional(string)<br/>    pod_cidr                           = optional(string)<br/>  })</pre> | n/a | yes |
| <a name="input_profile"></a> [profile](#input\_profile) | The profile for the master and worker nodes, including SKU sizing for master & worker nodes, node count & disk size. | <pre>object({<br/>    vm_size_master = optional(string)<br/>    vm_size_worker = optional(string)<br/>    node_count     = optional(number)<br/>    disk_size_gb   = optional(number)<br/>  })</pre> | n/a | yes |
| <a name="input_project_name"></a> [project\_name](#input\_project\_name) | The project name | `string` | n/a | yes |
| <a name="input_resource_group"></a> [resource\_group](#input\_resource\_group) | The resource group | <pre>object({<br/>    id       = string<br/>    name     = string<br/>    location = string<br/>    tags     = map(string)<br/>  })</pre> | n/a | yes |
| <a name="input_sequence_number"></a> [sequence\_number](#input\_sequence\_number) | The sequence number | `string` | `"01"` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_azurerm_redhat_openshift_cluster"></a> [azurerm\_redhat\_openshift\_cluster](#output\_azurerm\_redhat\_openshift\_cluster) | n/a |
| <a name="output_cluster_id"></a> [cluster\_id](#output\_cluster\_id) | Azure resource ID of the ARO cluster. |
| <a name="output_console_url"></a> [console\_url](#output\_console\_url) | n/a |
<!-- END_TF_DOCS -->
