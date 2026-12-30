variable "location" {
  description = "The Azure Region where the Resource Group should exist."
  type        = string
}

variable "environment" {
  description = "Environment (stage) where the resources will be created."
  type        = string
}

variable "source_image_reference" {
  description = "A source_image_reference block as defined below."
  type = object({
    publisher = string
    offer     = string
    sku       = string
    version   = string
  })
  default = {
    publisher = "Canonical"
    offer     = "ubuntu-26_04-lts"
    sku       = "server"
    version   = "latest"
  }
}

variable "username" {
  description = "Username to use for ssh key as defined below."
  type        = string
  default     = "tinyos"
}

variable "resource_group_name" {
  description = "The Name which should be used for this Resource Group."
  type        = string
}

variable "tags" {
  description = "A mapping of tags to assign to the resource."
  type        = map(any)
}

variable "ARM_SUBSCRIPTION_ID" {
  description = "The Subscription ID which should be used."
  type        = string
  sensitive   = true
}

variable "network_security_group_name" {
  description = "Specifies the name of the network security group."
  type        = string
}

variable "availability_set_name" {
  description = "Specifies the name of the availability set for the Load Balancer, Master, Worker Nodes."
  type        = string
}

variable "kubeServerNodePortStatus" {
  description = "HTTP Status port for the API Server to bind to."
  type        = number
  default     = 30021
}

variable "kubeServerNodePortHttp" {
  description = "HTTP port for the API Server to bind to."
  type        = number
  default     = 30080
}

variable "kubeServerNodePortHttps" {
  description = "HTTPS port for the API Server to bind to."
  type        = number
  default     = 30443
}

variable "kubeServerApiServerBindPort" {
  description = "Port for the API Server to bind to."
  type        = number
  default     = 6443
}

variable "haProxyStatsBindPort" {
  description = "Port where the Stats UI will be exposed."
  type        = number
  default     = 9000
}

variable "haProxyStatsUriPath" {
  description = "Stats URI path where the stats page will be exposed."
  type        = string
  default     = "/stats"
}

variable "haProxyStatsRefreshRate" {
  description = "Stats web page refresh rate."
  type        = string
  default     = "10s"
}

variable "playbook" {
  description = "Path to ansible playbook."
  type        = string
  default     = "playbook.yml"
}

variable "replayable" {
  description = "If 'true', the playbook will be executed on every 'terraform apply' and with that, the resource will be recreated."
  type        = bool
  default     = false
}

variable "sealed_secrets_namespace" {
  description = "The namespace where all sealed-secrets resources will be deployed."
  type        = string
  default     = "sealed-secrets"
}

variable "monitoringNamespace" {
  description = "The namespace where all monitoring resources will be deployed."
  type        = string
  default     = "monitoring"
}

variable "istioNamespace" {
  description = "The namespace in which istio core charts are to be installed."
  type        = string
  default     = "istio-system"
}

variable "openWebuiNamespace" {
  description = "The namespace in which openwebui charts are to be installed."
  type        = string
  default     = "openwebui"
}

variable "cloudflare_secretKeyRef_key" {
  description = "Name of key for the DNS secret."
  type        = string
  default     = "api-token"
}

variable "cloudflare_secretKeyRef_name" {
  description = "Name of secret for the DNS secret."
  type        = string
  default     = "cloudflare-api-token"
}

variable "certManagerNamespace" {
  description = "The namespace where the Cert-Manager will be deployed."
  type        = string
  default     = "cert-manager"
}

variable "argoCdNamespace" {
  description = "The namespace where the Argo CD manifests will be deployed."
  type        = string
  default     = "argo-cd"
}

variable "force_update" {
  description = "Force resource update through delete/recreate if needed."
  type        = bool
  default     = true
}

variable "dependency_update" {
  description = "Runs helm dependency update before installing the chart."
  type        = bool
  default     = true
}

variable "CLOUDFLARE_EMAIL" {
  description = "A registered Cloudflare email address."
  type        = string
  sensitive   = true
}

variable "cloudflare_api_token_name" {
  description = "The Cloudflare name for the API token for the specific case."
  type        = string
  default     = "api_token_cloudflare_external_dns"
}

variable "faasNamespace" {
  description = "The name space that we will use to deploy FaaS resources."
  type        = string
  default     = "faas"
}

variable "kubescapeNamespace" {
  description = "The name space that we will use to deploy kubescape resources."
  type        = string
  default     = "kubescape"
}

variable "knativeOperatorVersion" {
  description = "The version of the Knative operator to deploy."
  type        = string
  default     = "1.24.0"
}

variable "knativeNetIstioVersion" {
  description = "The version of the Knative operator to deploy."
  type        = string
  default     = "1.24.0"
}

variable "knativeServingName" {
  description = "The name where the Knative Serving will be used after deployment."
  type        = string
  default     = "knative-serving"
}

variable "knativeServingNamespace" {
  description = "The namespace where the Knative Serving will be deployed."
  type        = string
  default     = "knative-serving"
}

variable "knativeEventingName" {
  description = "The name where the Knative Eventing will be used as deployment."
  type        = string
  default     = "knative-eventing"
}

variable "knativeEventingNamespace" {
  description = "The namespace where the Knative Eventing will be deployed."
  type        = string
  default     = "knative-eventing"
}

variable "serviceCidr" {
  description = "Specify range of IP addresses for the service network."
  type        = string
  default     = "10.200.0.0/16"
}

variable "virtualNetworkRange" {
  description = "Azure Virtual Network IP range."
  type        = string
  default     = "10.240.0.0/16"
}

variable "k8sNodesSubnetRange" {
  description = "Azure Virtual Subnet Network IP range."
  type        = string
  default     = "10.240.0.0/16"
}

variable "podNetworkCidr" {
  description = "Specify range of IP addresses for the pod network."
  type        = string
  default     = "10.244.0.0/16"
}

variable "ingressReplicaCount" {
  description = "How many pods should be deployed for the IngressController."
  type        = number
}

variable "accelerated_networking_enabled" {
  description = "Enable Accelerated Networking. Needed for CNI."
  type        = bool
  default     = true
}

variable "kubernetes_version" {
  description = "Kubernetes version to install relevant packages. Do not include minor version."
  type        = string
  default     = "v1.37"
}

variable "crio_version" {
  description = "CRI-O uses the same basic project layout in OBS as Kubernetes."
  type        = string
  default     = "v1.37"
}

variable "status" {
  description = "Status of the token."
  type        = string
  default     = "active"
}

variable "ttl" {
  description = "Time To Live (TTL) of the DNS record in seconds."
  type        = number
  default     = 1
}

variable "managedDisks" {
  description = "Azure Disks to be created for Persistence Data."
  type = map(object({
    name                    = string
    disk_size_gb            = string
    create_option           = string
    storage_class_name      = string
    storage_account_type    = string
    persistent_volume_name  = string
    persistent_volume_claim = string
  }))
}

variable "kubeNamespace" {
  description = "The namespace for objects created by the Kubernetes system."
  type        = string
  default     = "kube-system"
}

variable "cloudConfigSecretName" {
  description = "Cloud config secret name."
  type        = string
  default     = "azure-cloud-provider"
}

variable "tempoSecretName" {
  description = "Tempo storage account secret name."
  type        = string
  default     = "tempo-traces-stg-key"
}

variable "tempoSecretKey" {
  description = "Tempo storage account secret key."
  type        = string
  default     = "tempo-traces-key"
}

variable "criSocket" {
  description = "Path to the CRI socket to connect."
  type        = string
  default     = "unix:///var/run/crio/crio.sock"
}

variable "kubeConfig" {
  description = "The kubeconfig file to use when talking to the cluster."
  type        = string
  default     = "/etc/kubernetes/admin.conf"
}

variable "issuer_name_prod" {
  description = "The role issuer name for Issuer Prod."
  type        = string
  default     = "letsencrypt-prod"
}

variable "issuer_name_stage" {
  description = "The role issuer name for Issuer Stage."
  type        = string
  default     = "letsencrypt-stage"
}

variable "istioHelmChartUrl" {
  description = "Istio Helm charts url."
  type        = string
  default     = "https://blob.istio.io/istio-release/charts"
}

variable "grafanaHelmChartUrl" {
  description = "Grafana Helm charts url."
  type        = string
  default     = "https://grafana.github.io/helm-charts"
}

variable "grafanaCommunityHelmChartUrl" {
  description = "Grafana Community Helm charts url."
  type        = string
  default     = "https://grafana-community.github.io/helm-charts"
}

variable "lokiNumberOfReplicas" {
  description = "The number of replicas for Loki Pod(s). Minimum 3 because of SimpleScalable deploymentMode."
  type        = number
}

variable "ollamaNumberOfReplicas" {
  description = "The number of replicas for Ollama Pod(s)."
  type        = number
}

variable "storage_account_name" {
  description = "Specifies the name of the storage account."
  type        = string
  default     = "salokiblob"
}

variable "role_definition_name" {
  description = "Assign an Azure role for access to blob data."
  type        = string
  default     = "Storage Blob Data Contributor"
}

variable "azureAD_application_name" {
  description = "The display name for the application."
  type        = string
  default     = "azureDiskCsiDriverApplication"
}

variable "storageClassProvisioner" {
  description = "The Azure Disks Container Storage Interface (CSI) driver is a CSI specification-compliant driver used by Azure Kubernetes Service (AKS) to manage the lifecycle of Azure Disk."
  type        = string
  default     = "disk.csi.azure.com"
}

variable "kubernetesDashboardNamespace" {
  description = "Kubernetes Dashboard Namespace."
  type        = string
  default     = "kubernetes-dashboard"
}

variable "azure_disks_role_definition_name" {
  description = "Assign an Azure Disk role for access to blob data."
  type        = string
  default     = "Contributor"
}

variable "skip_service_principal_aad_check" {
  description = "If the principal_id is a newly provisioned Service Principal set this value to true to skip the Azure Active Directory check which may fail due to replication lag."
  type        = bool
  default     = true
}

variable "headlampReplicaCount" {
  description = "Number of desired pods for Headlamp GUI."
  type        = number
}

variable "vault_password_file" {
  description = "Path to vault password file."
  type        = string
  default     = "~/.vault_password_file"
}

variable "default_action" {
  description = "Specifies the default action of allow or deny when no other rules match."
  type        = string
  default     = "Deny"
}

variable "bypass" {
  description = "Specifies whether traffic is bypassed for Logging/Metrics/AzureServices."
  type        = list(string)
  default     = ["AzureServices"]
}

variable "directory_permission" {
  description = "Permissions to set for directories created (before umask), expressed as string in numeric notation."
  type        = string
  default     = "0644"
}

variable "file_permission" {
  description = "Permissions to set for the output file (before umask), expressed as string in numeric notation."
  type        = string
  default     = "0600"
}

variable "kubeConfigFilename" {
  description = "The path to the file that will be created. Missing parent directories will be created."
  type        = string
  default     = "kube/config"
}

variable "ARM_SUBSCRIPTION_ID_STATE_FILE" {
  description = "The Subscription ID which should be used for the state file."
  type        = string
}

variable "ansible_hostname" {
  description = "When you try to reference a localhost and you don’t have it defined in inventory, Ansible will create an implicit one for you."
  type        = string
  default     = "localhost"
}

variable "ansible_connection" {
  description = "Tells Ansible to run tasks directly on the control node instead of opening an SSH connection."
  type        = string
  default     = "local"
}
