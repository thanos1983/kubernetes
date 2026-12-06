variable "admin_ssh_key_name" {
  description = "One or more admin_ssh_key blocks as defined below."
  type        = string
  default     = "tinyos"
}

variable "admin_ssh_key" {
  description = "One or more admin_ssh_key blocks as defined below."
  type        = string
  default     = "~/.ssh/id_ed25519.pub"
}

variable "labels" {
  description = "A mapping of tags to assign to the resource."
  type        = map(any)
}

variable "ARM_SUBSCRIPTION_ID" {
  description = "The Subscription ID which should be used."
  type        = string
  sensitive   = true
}

variable "ARM_SUBSCRIPTION_ID_STATE_FILE" {
  description = "The Subscription ID which should be used for storing the state file."
  type        = string
}

variable "ingressPortHttp" {
  description = "HTTP port for the API Server to bind to."
  type        = number
  default     = 80
}

variable "ingressPortHttps" {
  description = "HTTPS port for the API Server to bind to."
  type        = number
  default     = 443
}

variable "kubeServerApiBindPort" {
  description = "Port for the API Server to bind to."
  type        = number
  default     = 6443
}

variable "rke2SupervisorApiServerBindPort" {
  description = "Port for the RKE2 supervisor API Server to bind to."
  type        = number
  default     = 9345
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

variable "kubeConfigDestination" {
  description = "Location for the kube config file path."
  type        = string
  default     = "~/.kube/config"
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

variable "HETZNER_API_TOKEN" {
  description = "Hetzner Cloud API Token."
  type        = string
  sensitive   = true
}

variable "CLOUDFLARE_EMAIL" {
  description = "A registered Cloudflare email address."
  type        = string
  sensitive   = true
}

variable "CLOUDFLARE_API_KEY" {
  description = "The API key for operations."
  type        = string
  sensitive   = true
}

variable "cloudflare_api_token_name" {
  description = "The Cloudflare name for the API token for the specific case."
  type        = string
  default     = "api_token_cloudflare_external_dns"
}

variable "kind" {
  description = "Ingress controller kind of deployment."
  type        = string
}

variable "type" {
  description = "The connection type."
  type        = string
  default     = "ssh"
}

variable "kubernetes_version" {
  description = "Kubernetes version to install relevant packages."
  type        = string
  default     = "v1.34.3"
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

variable "username" {
  description = "Username for SSH to the server."
  type        = string
  default     = "tinyos"
}

variable "placement_group" {
  description = "Name of the Placement Group."
  type        = string
  default     = "spread-placement-group"
}

variable "vault_password_file" {
  description = "Path to vault password file."
  type        = string
  default     = "~/.vault_password_file"
}

variable "ubuntu_image_version" {
  description = "Name of the OS image the server to be created for."
  type        = string
  default     = "ubuntu-24.04"
}

variable "floating_ip" {
  description = "Provides a Hetzner Cloud Floating IP to represent a publicly-accessible static IP"
  type = object({
    name = string
    type = string
  })
}

variable "notify_master" {
  description = "Notify Master keepalived script path."
  type        = string
  default     = "/etc/keepalived/failover.sh"
}

variable "interface" {
  description = "Keepalived network interface to bind the virtual IP."
  type        = string
  default     = "eth0"
}

variable "ipv4_enabled" {
  description = "Enable / disable ipv4 primary IP."
  type        = bool
  default     = true
}

variable "ipv6_enabled" {
  description = "Enable / disable ipv4 primary IP."
  type        = bool
  default     = false
}

variable "ingressClass" {
  description = "Type of Ingress controller installed on k8s cluster."
  type        = string
  default     = "nginx"
}

variable "clusterIssuerName" {
  description = "A profile for your ACME orders."
  type        = string
  validation {
    condition     = contains(["letsencrypt-prod", "letsencrypt-staging"], var.clusterIssuerName)
    error_message = "Invalid input, options: \"letsencrypt-prod\", \"letsencrypt-staging\"."
  }
  default = "letsencrypt-staging"
}
