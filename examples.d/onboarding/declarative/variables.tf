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

variable "key_vault_id" {
  description = "Resource ID of the existing Azure Key Vault for cluster registrations."
  type        = string
}

variable "expiration_date" {
  description = "Future UTC expiry for the registration in RFC3339 format, without fractional seconds."
  type        = string

  validation {
    condition     = can(regex("^\\d{4}-\\d{2}-\\d{2}T\\d{2}:\\d{2}:\\d{2}Z$", var.expiration_date)) && can(timeadd(var.expiration_date, "0s"))
    error_message = "Use an RFC3339 UTC timestamp such as 2030-01-01T00:00:00Z."
  }
}
