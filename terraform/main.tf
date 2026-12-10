terraform {
  required_version = ">= 1.9.0"

  # State persistant : stocké dans un Secret du projet (tfstate-default-fastapi-state).
  # Le namespace est fourni par la variable d'environnement KUBE_NAMESPACE.
  backend "kubernetes" {
    secret_suffix = "fastapi-state"
    config_path   = "~/.kube/config"
  }

  required_providers {
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 2.33"
    }
  }
}

# Le kubeconfig est écrit par le workflow CD à partir du secret KUBECONFIG_CONTENT.
# Son contexte courant pointe déjà vers le cluster du Sandbox.
provider "kubernetes" {
  config_path = "~/.kube/config"
}

# Fourni par le workflow via la variable d'environnement TF_VAR_namespace_name.
variable "namespace_name" {
  description = "Existing OpenShift Developer Sandbox namespace"
  type        = string
}

resource "kubernetes_config_map" "app_config" {
  metadata {
    name      = "fastapi-config"
    namespace = var.namespace_name
  }

  data = {
    APP_NAME    = "fastapi-starter"
    ENVIRONMENT = "production"
  }
}
