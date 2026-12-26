# Register ARO with Argo CD

Use a separate management cluster running Argo CD in `argocd`. Its application controller must resolve the ARO API hostname, reach port 6443 and trust the API certificate. The Azure Reader grant is optional and separate from OpenShift access.

On the **workload** cluster, create the `demo` namespace and apply [the service account and RoleBinding](workload-rbac.yaml) and [the token Secret](workload-token.yaml). The `edit` role lets the account modify workloads and read Secrets in this namespace. Use a dedicated namespace and narrow the role for production.

Both examples require Terraform 1.11 or later. Supply the HTTPS API URL, the base64-encoded CA bundle from a trusted kubeconfig and the service account token through the ephemeral `TF_VAR_bearer_token` input. Avoid logging the token or putting it in a file. The write-only payload stays out of Terraform state. The destination Secret still contains a usable credential.

- [Automated](automated/) needs a management kubeconfig and context. Terraform owns the Secret.
- [Declarative](declarative/) needs an existing Key Vault, write access for Terraform and an External Secrets Operator installation on the management cluster. Supply a future UTC `expiration_date` for the Key Vault registration and rotate before expiry. Expiring the Key Vault entry does not revoke the OpenShift token. Configure workload identity federation for `system:serviceaccount:argocd:aro-vault-reader` and grant the reader access to the registration secret. Replace the three placeholders in `secret-store.yaml` before reconciling the Kustomize directory. ESO owns the Secret.

Choose one path per cluster. For rotation, create a new token Secret, supply the replacement token and increment `revision`. Verify that Argo CD can sync an application in `demo` before deleting the old token Secret. The example uses a manually managed long-lived token. Revoke it when retiring the registration.
