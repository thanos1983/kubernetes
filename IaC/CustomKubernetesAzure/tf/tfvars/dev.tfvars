location                           = "North Europe"
environment                        = "dev"
resource_group_name                = "dev_k8s_kubeadm"
ingressReplicaCount                = 2
lokiNumberOfReplicas               = 3
ollamaNumberOfReplicas             = 1
headlampReplicaCount               = 1
network_security_group_name        = "k8s-dev-nsg01"
platform_fault_domain_count        = 2
platform_update_domain_count       = 3
master_nodes_availability_set_name = "masterNodesDevAvailabilitySet"

tags = {
  containerApps = "true"
  createdWith   = "Terraform"
  environment   = "prod"
  team          = "containers"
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
  disk-storage = {
    disk_size_gb            = "10"
    name                    = "disk-storage"
    create_option           = "Empty"
    storage_account_type    = "Standard_LRS"
    persistent_volume_name  = "disk-storage"
    persistent_volume_claim = "disk-storage"
    storage_class_name      = "azuredisk-default"
  }
}
