terraform {
  required_version = ">= 1.11.0"
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 5.16"
    }
  }
}

provider "azurerm" {
  features {}
}

locals {
  registration = {
    name       = "example-aro"
    server     = var.api_url
    namespaces = "demo"
    config = jsonencode({
      bearerToken = var.bearer_token
      tlsClientConfig = {
        caData   = var.ca_data
        insecure = false
      }
    })
  }
}

# Trivy cannot resolve the mandatory RFC 3339 expiration_date input.
# Review this exception by 2027-03-31.
#trivy:ignore:AZU-0017:exp:2027-03-31
resource "azurerm_key_vault_secret" "cluster" {
  name             = "example-aro-registration"
  key_vault_id     = var.key_vault_id
  content_type     = "application/json"
  expiration_date  = var.expiration_date
  value_wo         = jsonencode(local.registration)
  value_wo_version = var.revision
}
