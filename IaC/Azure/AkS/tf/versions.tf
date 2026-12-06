terraform {
  required_providers {
    ansible = {
      source  = "ansible/ansible"
      version = "1.5.2"
    }
    azuread = {
      source  = "hashicorp/azuread"
      version = "3.10.0"
    }
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "5.16.0"
    }
    helm = {
      source  = "hashicorp/helm"
      version = "3.3.0"
    }
    cloudflare = {
      source  = "cloudflare/cloudflare"
      version = "5.29.0"
    }
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "3.6.0"
    }
    kubectl = {
      source  = "alekc/kubectl"
      version = "3.0.3"
    }
  }
  backend "azurerm" {}
  required_version = ">= 0.18.0"
}