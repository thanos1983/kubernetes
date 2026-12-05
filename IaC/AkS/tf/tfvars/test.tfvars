sku_tier    = "Standard"
location    = "West Europe"
environment = "test"
acme_server = "https://acme-v02.api.letsencrypt.org/directory"
# acme_server         = "https://acme-staging-v02.api.letsencrypt.org/directory"
issuer_name            = "letsencrypt-stage"
secret_key_ref         = "letsencrypt-stage"
storage_account        = "stdemotestaks"
aks_cluster_name       = "demo_test_aks_cluster"
kubernetes_version     = "1.37.1"
resource_group_name    = "demoTestRG"
ingressReplicaCount    = 1
headlampReplicaCount   = 1
ollamaNumberOfReplicas = 1
lokiNumberOfReplicas   = 3

storage_account_container_names = {
  loki_container_chunk = "loki-chunk"
  loki_container_ruler = "loki-ruler"
  loki_container_admin = "loki-admin"
  tempo_container_name = "tempo-traces"
}

default_node_pool_block = {
  name                        = "aks"
  vm_size                     = "Standard_A8_v2"
  max_pods                    = 250
  node_count                  = 3
  temporary_name_for_rotation = "aksrotation"
  upgrade_settings_block = {
    drain_timeout_in_minutes      = 0
    node_soak_duration_in_minutes = 0
    max_surge                     = "10%"
  }
}

tags = {
  createdWith = "Terraform"
  environment = "test"
  purpose     = "devops"
  team        = "demo"
  vendor      = "test"
}

managedDisks = {
  prometheus = {
    disk_size_gb            = "10"
    create_option           = "Empty"
    name                    = "prometheus"
    storage_account_type    = "Standard_LRS"
    persistent_volume_name  = "azuredisk-prometheus"
    persistent_volume_claim = "prometheus-server"
    storage_class_name      = "azuredisk-prometheus"
  }
  grafana = {
    disk_size_gb            = "10"
    create_option           = "Empty"
    name                    = "grafana"
    storage_account_type    = "Standard_LRS"
    persistent_volume_name  = "azuredisk-grafana"
    persistent_volume_claim = "grafana"
    storage_class_name      = "azuredisk-grafana"
  }
  ollama = {
    disk_size_gb            = "10"
    name                    = "open-webui-ollama"
    create_option           = "Empty"
    storage_account_type    = "Standard_LRS"
    persistent_volume_name  = "open-webui-ollama"
    persistent_volume_claim = "open-webui-ollama"
    storage_class_name      = "azuredisk-ollama"
  }
  openwebui = {
    disk_size_gb            = "2"
    name                    = "open-webui"
    create_option           = "Empty"
    storage_account_type    = "Standard_LRS"
    persistent_volume_name  = "open-webui"
    persistent_volume_claim = "open-webui"
    storage_class_name      = "azuredisk-openwebui"
  }
  openwebui-pipelines = {
    disk_size_gb            = "2"
    name                    = "open-webui-pipelines"
    create_option           = "Empty"
    storage_account_type    = "Standard_LRS"
    persistent_volume_name  = "open-webui-pipelines"
    persistent_volume_claim = "open-webui-pipelines"
    storage_class_name      = "azuredisk-openwebui-pipelines"
  }
  tempo-storage = {
    disk_size_gb            = "10"
    name                    = "tempo-storage"
    create_option           = "Empty"
    storage_account_type    = "Standard_LRS"
    persistent_volume_name  = "tempo-storage"
    persistent_volume_claim = "storage-tempo-0"
    storage_class_name      = "azuredisk-tempo"
  }
  kubescape-storage = {
    disk_size_gb            = "5"
    name                    = "kubescape-storage"
    create_option           = "Empty"
    storage_account_type    = "Standard_LRS"
    persistent_volume_name  = "kubescape-storage"
    persistent_volume_claim = "kubescape-storage"
    storage_class_name      = "azuredisk-kubescape"
  }
}
