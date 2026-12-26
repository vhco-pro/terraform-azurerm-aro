# Azure Red Hat OpenShift

Source revision `d81ea53380bbd8cbdf7e21b302e93e7ab59608d7`. The view shows deployment inputs, ownership and the path to the workload API.

| ID | Label | Parent ID | Status | Evidence |
| --- | --- | --- | --- | --- |
| network | Existing network | 1 | documented | data.tf:6–33 |
| aro | ARO cluster | 1 | documented | cluster.tf:1–44 |
| dns | Private DNS zone | 1 | documented | dns.tf:1–27 |
| sp | Service principal | 1 | documented | service-principal.tf:1–36; iam.tf:1–44 |
| mi | Managed identities | 1 | documented | cluster.tf:54–75; variables.tf:142–178 |
| argo | Argo CD | 1 | documented | iam.tf:46–51; examples.d/onboarding/README.md |

| ID | Source ID | Target ID | Label | Status | Evidence |
| --- | --- | --- | --- | --- | --- |
| vnet | network | aro | Subnets | documented | cluster.tf:26–44 |
| records | aro | dns | Records | documented | dns.tf:7–27 |
| default | sp | aro | Default identity | documented | cluster.tf:46–52 |
| managed | mi | aro | Alternative | documented | cluster.tf:54–75 |
| api | argo | aro | OpenShift API · HTTPS 6443 | documented | examples.d/onboarding/automated/variables.tf:1–9; examples.d/onboarding/README.md |

## Assets

[Azure Architecture Icons](https://learn.microsoft.com/en-us/azure/architecture/icons/) V25, [CNCF artwork](https://github.com/cncf/artwork/tree/master/projects/argo) and [Simple Icons](https://simpleicons.org/).

## Unresolved

The deployment determines the actual network routes, DNS resolvers and identity assignments. The diagram does not establish live connectivity.
