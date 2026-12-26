# ARO Architecture and Implementation

This document details the complete architecture of our Azure Red Hat OpenShift (ARO) platform and how it is implemented in this Terraform module.

For official Azure documentation, see [ARO Networking Concepts](https://learn.microsoft.com/en-us/azure/openshift/concepts-networking#networking-components).

## 1. Virtual Network Setup

**Requirements:**
- ARO requires an existing virtual network with separate subnets for master and worker nodes
- Subnets must be minimum /27 in size to accommodate resources and growth
- Service endpoints for `Microsoft.Storage` and `Microsoft.ContainerRegistry` must be enabled on both subnets
- [List of all components](https://learn.microsoft.com/en-us/azure/openshift/concepts-networking#networking-components)

**Implementation in Module:**
- **File:** `data.tf`
- The module imports existing virtual network and subnets via data sources
- Validates that master and worker subnets are different (see `variables.tf` validation)
- **User Responsibility:** Create the virtual network and subnets with proper service endpoints in your network repository before using this module

## 2. Route Tables

**Requirements:**
- Separate route tables for master and worker subnets
- Service principal mode requires Network Contributor access to both route tables.
- Managed identity mode requires caller-managed role assignments for the attached route tables.

**Implementation in Module:**
- **File:** `data.tf`
- Data sources import existing route tables for both master and worker subnets
- **File:** `iam.tf`
- In service principal mode, role assignments grant Network Contributor permissions to:
  - ARO service principal on master route table
  - RedHat OpenShift RP service principal on master route table
  - ARO service principal on worker route table
  - RedHat OpenShift RP service principal on worker route table
- **User Responsibility:** Create route tables and associate them with the subnets before deployment

## 3. Network Security Groups (NSGs)

**Requirements:**
- ARO automatically creates and manages NSGs for the cluster
- These NSGs are immutable and locked by ARO
- Subnets should NOT have pre-existing NSGs attached

**Implementation in Module:**
- **Not Implemented:** The module does not manage NSGs
- ARO handles NSG creation and management automatically during cluster deployment
- **User Responsibility:** Ensure subnets do NOT have NSGs attached before creating the cluster
- **Note:** ARO creates ControlPlane and Worker NSGs automatically in a managed resource group

## 4. IP Address Management (CIDR Blocks)

**Requirements:**
- Pod CIDR and Service CIDR must not overlap with each other or existing network spaces
- Service CIDR should be at least /24 (recommended /22 or larger for production)
- **Critical:** Certain IP ranges are internally reserved by OpenShift and must be avoided in all CIDR definitions

**Implementation in Module:**
- **File:** `cluster.tf`
- Pod CIDR: Configurable via `var.networking.pod_cidr`, defaults to `10.128.0.0/14` (provides ~262k pod IPs)
  - This is the OpenShift default Pod CIDR range
  - Selected to avoid conflicts with Azure reserved addresses and OpenShift internal networking
  - Each node receives a /23 subnet (512 IPs) from this range
- Service CIDR: Configurable via `var.networking.service_cidr`, defaults to `172.30.0.0/16`
- **File:** `variables.tf`
- **Validations implemented:**
  - Service CIDR must be at least /22 or larger
  - Pod CIDR and Service CIDR cannot use CGNAT range (100.64.0.0/10)
  - Pod CIDR and Service CIDR cannot use link-local range (169.254.0.0/16)
  - Both CIDRs must be valid CIDR notation
- **User Responsibility:** Ensure these CIDR blocks don't overlap with your existing network infrastructure or reserved ranges

> [!NOTE]
> For detailed information about CIDR planning, reserved IP ranges, and recommendations, see [ARO networking requirements](https://learn.microsoft.com/en-us/azure/openshift/concepts-networking).

## 5. Load Balancers and Endpoints

**Requirements:**
- ARO creates internal and/or public load balancers based on visibility settings
- API Server and Ingress endpoints can be public or private

**Implementation in Module:**
- **File:** `cluster.tf`
- API Server visibility: Configurable via `var.api_server_visibility`, defaults to `Private`
- Ingress visibility: Configurable via `var.ingress_visibility`, defaults to `Private`
- **File:** `variables.tf`
- Both variables validated to ensure only `Public` or `Private` values are accepted
- ARO automatically creates load balancers in the managed resource group based on visibility settings
- **Outputs:** API and Ingress IP addresses are exposed via `outputs.tf`

## 6. DNS Configuration

**Requirements:**
- Custom domains require DNS A records pointing to API server and ingress IPs
- ARO uses CoreDNS internally and does not allow custom DNS servers within the VNet

**Implementation in Module:**
- **File:** `dns.tf`
- Creates Private DNS A record for API server: `api.{cluster_name}.{dns_zone}`
- Creates Private DNS A record for ingress (wildcard): `*.apps.{cluster_name}.{dns_zone}`
- DNS zone must exist and be provided via `var.dns_zone_name` and `var.dns_zone_rg_name`
- Records point to the private IPs from the ARO cluster
- **File:** `locals.tf`
- Cluster domain name follows pattern: `{cluster_name}.{dns_zone_name} when a custom zone is supplied; otherwise the cluster name is used as the Azure-managed DNS prefix`
- **User Responsibility:** Create the private DNS zone before deployment
- **Optional:** DNS configuration only occurs if `dns_zone_name` is provided

## 7. Cluster identity and role assignments

**Service principal mode (default)**

**Implementation in Module:**
- **File:** `service-principal.tf`
- Creates Azure AD application with naming convention: `{cluster_name}-spn`
- Creates service principal from the application
- Generates service principal password automatically
- **File:** `iam.tf`
- Creates 6 role assignments:
  - ARO SPN → Network Contributor → Virtual Network
  - RedHat RP → Network Contributor → Virtual Network
  - ARO SPN → Network Contributor → Master Route Table
  - RedHat RP → Network Contributor → Master Route Table
  - ARO SPN → Network Contributor → Worker Route Table
  - RedHat RP → Network Contributor → Worker Route Table
- **Note:** Terraform state contains service principal credentials. Protect the state backend and restrict access.

**Managed identity mode**

Pass one user-assigned identity for the cluster and one per platform operator through `managed_identity`. The caller provisions the [required role assignments](https://learn.microsoft.com/azure/openshift/howto-create-openshift-cluster) before cluster creation. The module omits the generated service principal, password rotation and six Network Contributor assignments. See the [README](../README.md#cluster-identity) for an example.

**Optional Argo CD access**

In either mode, `argocd_principal_id` grants Azure Reader at the cluster scope. Configure OpenShift credentials and RBAC separately.

## 8. API and Ingress Visibility

**Current Configuration:**
- Both API Server and Ingress are configured as **Private**
- Access requires connectivity to the virtual network (VPN, ExpressRoute, or peering)

**Outputs Available:**
- `api_ip_address`: Private IP of the API server
- `api_url`: Full URL to the API server
- `ingress_ip_address`: Private IP of the ingress controller
- `console_url`: URL to access the OpenShift web console

## Network Checklist

Before deploying ARO with this module, ensure:

- [ ] Virtual network exists with at least two subnets (minimum /27 each)
- [ ] Service endpoints enabled on both subnets: `Microsoft.Storage` and `Microsoft.ContainerRegistry`
- [ ] Route tables created and associated with master and worker subnets
- [ ] No NSGs attached to the subnets
- [ ] Pod CIDR (10.128.0.0/14) doesn't overlap with your network
- [ ] Service CIDR doesn't overlap with your network (default: 172.30.0.0/16)
- [ ] ARO resource provider object ID supplied for service principal mode, or managed identities and required grants configured for managed identity mode
- [ ] (Optional) Private DNS zone created if using custom DNS

## Potential Improvements

**NSG Validation:** Add validation to ensure subnets don't have NSGs attached before deployment
