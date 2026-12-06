provider "cloudflare" {
  email   = local.decoded_vault_yaml.cloudflare.email
  api_key = local.decoded_vault_yaml.cloudflare.api_key
}

provider "azurerm" {
  features {
    resource_group {
      prevent_deletion_if_contains_resources = true
    }
  }
  subscription_id = var.ARM_SUBSCRIPTION_ID # set as env variable
}

provider "hcloud" {
  token = var.HETZNER_API_TOKEN
}

provider "helm" {
  kubernetes = {
    config_path = var.kubeConfigDestination
  }
}

provider "ansible" {}
