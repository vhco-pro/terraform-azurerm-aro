terraform {
  required_version = ">= 1.11.0"
  required_providers {
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 3.6"
    }
  }
}

provider "kubernetes" {
  config_path    = var.management_kubeconfig
  config_context = var.management_context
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

resource "kubernetes_secret_v1" "cluster" {
  metadata {
    name      = "cluster-example-aro"
    namespace = "argocd"
    labels = {
      "argocd.argoproj.io/secret-type" = "cluster"
    }
  }

  type             = "Opaque"
  data_wo          = local.registration
  data_wo_revision = var.revision
}
