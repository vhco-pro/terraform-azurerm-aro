variable "api_url" {
  description = "ARO API URL from the cluster module, including the port."
  type        = string

  validation {
    condition     = can(regex("^https://[a-zA-Z0-9.-]+:6443$", var.api_url))
    error_message = "Use the HTTPS API endpoint on port 6443."
  }
}

variable "ca_data" {
  description = "Base64-encoded PEM CA bundle for the ARO API."
  type        = string

  validation {
    condition     = can(regex("-----BEGIN CERTIFICATE-----", base64decode(var.ca_data)))
    error_message = "Provide the base64-encoded CA bundle from a trusted kubeconfig."
  }
}

variable "bearer_token" {
  description = "Token for the namespace-scoped OpenShift service account."
  type        = string
  sensitive   = true
  ephemeral   = true

  validation {
    condition     = length(trimspace(var.bearer_token)) > 0
    error_message = "Provide the OpenShift service account token."
  }
}

variable "revision" {
  description = "Start at one and increment for every change to the registration payload."
  type        = number
  default     = 1

  validation {
    condition     = var.revision >= 1 && floor(var.revision) == var.revision
    error_message = "Use a positive integer revision."
  }
}

variable "management_kubeconfig" {
  description = "Path to the management cluster kubeconfig."
  type        = string
}

variable "management_context" {
  description = "Context for the cluster that runs Argo CD."
  type        = string
}
