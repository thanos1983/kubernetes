# Load the Ansible Vault file
module "project_ansible_vault" {
  source              = "git@github.com:thanos1983/terraform//Ansible/modules/Vault"
  vault_file          = local.vault_dir_file
  vault_password_file = var.vault_password_file
}

# Create Resource Group
module "project_resource_group" {
  source              = "git@github.com:thanos1983/terraform//Azure/modules/ResourceGroup"
  tags                = var.tags
  location            = var.location
  resource_group_name = var.resource_group_name
}

# Create necessary AzureAD Application
module "project_application_azure_disks" {
  source       = "git@github.com:thanos1983/terraform//Azure/modules/Application"
  display_name = var.azureAD_application_name
  owners       = [data.azurerm_client_config.current.object_id]
  password_block = {
    display_name = "azureDiskCsiDriverAadClientSecret"
  }
}

# Create Service Principal for Application
module "project_application_service_principal_azure_disks" {
  source    = "git@github.com:thanos1983/terraform//Azure/modules/ServicePrincipal"
  owners    = [data.azurerm_client_config.current.object_id]
  client_id = module.project_application_azure_disks.client_id
}

# Create RBAC Assignment for the Disk Application
module "project_application_service_principal_rbac_azure_disks" {
  source                           = "git@github.com:thanos1983/terraform//Azure/modules/RoleAssignment"
  role_definition_name             = var.azure_disks_role_definition_name
  skip_service_principal_aad_check = var.skip_service_principal_aad_check
  scope                            = data.azurerm_subscription.subscription.id
  principal_id                     = module.project_application_service_principal_azure_disks.object_id
}

# Create Cloudflare Api Token for External DNS
module "project_cloudflare_api_token" {
  source   = "git@github.com:thanos1983/terraform//Cloudflare/modules/ApiToken"
  status   = var.status
  policies = local.cloudflare_policies
  name     = var.cloudflare_api_token_name
}

# Create Network Security Group
module "project_network_security_group" {
  source               = "git@github.com:thanos1983/terraform//Azure/modules/NetworkSecurityGroup"
  tags                 = var.tags
  security_rule_blocks = local.security_rules
  name                 = var.network_security_group_name
  resource_group_name  = module.project_resource_group.name
  location             = module.project_resource_group.location
}

# Create virtual network
module "project_virtual_network" {
  source              = "git@github.com:thanos1983/terraform//Azure/modules/VirtualNetwork"
  tags                = var.tags
  name                = local.network.virtual_network.name
  resource_group_name = module.project_resource_group.name
  location            = module.project_resource_group.location
  address_space       = local.network.virtual_network.address_space
}

# Create Virtual Networks Subnets
module "project_virtual_network_subnet" {
  source = "git@github.com:thanos1983/terraform//Azure/modules/VirtualNetworkSubNet"
  service_endpoint_blocks = [{
    service = "Microsoft.Storage"
  }]
  resource_group_name  = module.project_resource_group.name
  virtual_network_name = module.project_virtual_network.name
  name                 = local.network.virtual_network.subnet.k8s.name
  address_prefixes     = local.network.virtual_network.subnet.k8s.address_prefixes
}

# Create Storage Account for Blob Storage for (Loki)
module "project_storage_account" {
  source              = "git@github.com:thanos1983/terraform//Azure/modules/StorageAccount"
  tags                = var.tags
  name                = var.storage_account_name
  resource_group_name = module.project_resource_group.name
  location            = module.project_resource_group.location
}

# Assign Network Security Group to the Subnet
module "project_network_security_group_association" {
  source                    = "git@github.com:thanos1983/terraform//Azure/modules/SubnetNetworkSecurityGroupAssociation"
  network_security_group_id = module.project_network_security_group.id
  subnet_id                 = module.project_virtual_network_subnet.id
}

# Create Storage Account Network Rules
module "project_storage_account_network_rules" {
  source                     = "git@github.com:thanos1983/terraform//Azure/modules/StorageAccountNetworkRules"
  bypass                     = var.bypass
  default_action             = var.default_action
  storage_account_id         = module.project_storage_account.id
  virtual_network_subnet_ids = [module.project_virtual_network_subnet.id]
  depends_on = [
    module.project_network_security_group_association
  ]
}

# Create Storage Account Container for Blob Storage for (Loki)
module "project_storage_account_container" {
  source             = "git@github.com:thanos1983/terraform//Azure/modules/StorageContainer"
  for_each           = local.storage_account_container
  name               = each.value.name
  storage_account_id = module.project_storage_account.id
}

# Create Virtual Machine Availability Set all node(s)
module "project_nodes_availability_set" {
  source              = "git@github.com:thanos1983/terraform//Azure/modules/AvailabilitySet"
  tags                = var.tags
  name                = var.availability_set_name
  resource_group_name = module.project_resource_group.name
  location            = module.project_resource_group.location
}

# Create public IP(s) for Load Balancer Node(s)
module "project_nodes_public_ips" {
  source              = "git@github.com:thanos1983/terraform//Azure/modules/PublicIP"
  for_each            = local.haPoxyLoadBalancer
  tags                = var.tags
  sku                 = each.value.public_ip.sku
  name                = each.value.public_ip.name
  resource_group_name = module.project_resource_group.name
  domain_name_label   = each.value.public_ip.domain_name_label
  allocation_method   = each.value.public_ip.allocation_method
  location            = module.project_resource_group.location
}

# Create DNS record for Knative domain(s) and Root domain(s)
module "project_dns_records" {
  source   = "git@github.com:thanos1983/terraform//Cloudflare/modules/DnsRecord"
  for_each = local.cloudFlareTypeDnsRecord
  ttl      = each.value.ttl
  type     = each.value.type
  name     = each.value.name
  content  = each.value.content
  proxied  = each.value.proxied
  zone_id  = local.decoded_vault_yaml.cloudflare.zone_id
}

# Create Cloudflare Zone Setting(s)
module "project_cloudflare_zone_settings" {
  source     = "git@github.com:thanos1983/terraform//Cloudflare/modules/ZoneSetting"
  for_each   = local.cloudFlareZoneSettings
  value      = each.value.value
  setting_id = each.value.setting_id
  zone_id    = local.decoded_vault_yaml.cloudflare.zone_id
}

# Create Network Interfaces for Master node(s)
module "project_nodes_network_interfaces" {
  source   = "git@github.com:thanos1983/terraform//Azure/modules/NetworkInterface"
  for_each = merge(local.haPoxyLoadBalancer, local.master_nodes, local.worker_nodes)
  tags     = var.tags
  name     = each.value.network_interface.name
  ip_configuration_blocks = [
    {
      subnet_id                     = module.project_virtual_network_subnet.id
      name                          = each.value.network_interface.ip_configuration.name
      public_ip_address_id          = try(module.project_nodes_public_ips[each.key].id, null)
      private_ip_address            = each.value.network_interface.ip_configuration.private_ip_address
      private_ip_address_allocation = each.value.network_interface.ip_configuration.private_ip_address_allocation
    }
  ]
  accelerated_networking_enabled = var.accelerated_networking_enabled
  resource_group_name            = module.project_resource_group.name
  location                       = module.project_resource_group.location
  ip_forwarding_enabled          = each.value.network_interface.ip_forwarding_enabled
}

# Create necessary Azure Disk(s)
module "project_azure_disks" {
  source               = "git@github.com:thanos1983/terraform//Azure/modules/ManagedDisk"
  for_each             = var.managedDisks
  tags                 = var.tags
  name                 = each.value.name
  disk_size_gb         = each.value.disk_size_gb
  create_option        = each.value.create_option
  storage_account_type = each.value.storage_account_type
  resource_group_name  = module.project_resource_group.name
  location             = module.project_resource_group.location
}

# Create Load Balancer, Master and Worker node(s) - Linux Virtual Machine(s)
module "project_main_nodes" {
  source   = "git@github.com:thanos1983/terraform//Azure/modules/LinuxVirtualMachine"
  for_each = merge(local.haPoxyLoadBalancer, local.master_nodes, local.worker_nodes)
  os_disk_block = {
    name                 = each.value.linux_virtual_machine.os_disk.name
    caching              = each.value.linux_virtual_machine.os_disk.caching
    disk_size_gb         = each.value.linux_virtual_machine.os_disk.disk_size_gb
    storage_account_type = each.value.linux_virtual_machine.os_disk.storage_account_type
  }
  admin_ssh_key_blocks = [
    {
      username   = local.decoded_vault_yaml.sshKeys.tinyos_home.username
      public_key = local.decoded_vault_yaml.sshKeys.tinyos_home.public_key
    },
    {
      username   = local.decoded_vault_yaml.sshKeys.tinyos_office.username
      public_key = local.decoded_vault_yaml.sshKeys.tinyos_office.public_key
    }
  ]
  tags                         = var.tags
  admin_username               = var.username
  source_image_reference_block = var.source_image_reference
  resource_group_name          = module.project_resource_group.name
  size                         = each.value.linux_virtual_machine.size
  name                         = each.value.linux_virtual_machine.name
  location                     = module.project_resource_group.location
  availability_set_id          = module.project_nodes_availability_set.id
  custom_data                  = each.value.linux_virtual_machine.custom_data
  network_interface_ids        = [module.project_nodes_network_interfaces[each.key].id]
  depends_on = [
    module.project_azure_disks
  ]
}

# Assign RBAC role for all worker nodes towards the Storage Account
module "project_rbac_worker_nodes" {
  source               = "git@github.com:thanos1983/terraform//Azure/modules/RoleAssignment"
  for_each             = merge(local.master_nodes, local.worker_nodes)
  role_definition_name = var.role_definition_name
  scope                = data.azurerm_subscription.subscription.id
  principal_id         = module.project_main_nodes[each.key].identity[0].principal_id
}

# Create Kubeadm certs for cluster initialization
module "project_k8s_ansible_playbook_generate_certs" {
  source     = "git@github.com:thanos1983/terraform//Ansible/modules/Playbook"
  playbook   = var.playbook
  replayable = var.replayable
  tags       = ["kubeadmCerts"]
  name       = var.ansible_hostname
  extra_vars = {
    ansible_user       = var.username
    ansible_hostname   = var.ansible_hostname
    ansible_connection = var.ansible_connection
  }
}

# Ansible role to wait for Cloud Init file on node(s) to complete
module "project_k8s_ansible_wait_for_cloud_init" {
  source     = "git@github.com:thanos1983/terraform//Ansible/modules/Playbook"
  for_each   = merge(local.haPoxyLoadBalancer, local.master_nodes, local.worker_nodes)
  playbook   = var.playbook
  replayable = var.replayable
  tags       = each.value.tags
  name       = module.project_main_nodes[each.key].public_ip_address
  extra_vars = {
    ansible_user = var.username
  }
}

# Extract kubernetes certificate key which is encrypted
data "external" "certs" {
  program = ["bash", "${path.module}/scripts/decodeAnsibleVaultFile.sh"]

  query = {
    # arbitrary map from strings to strings, passed
    # to the external program as the data query.
    vaultencryptedfile = local.vault_file
  }
}

# Instantiate Prime Master Node
resource "terraform_data" "prime_master_node" {
  connection {
    # Target (Private) Host Details
    type = "ssh"
    user = var.username
    host = local.master_nodes["master01"].network_interface.ip_configuration.private_ip_address

    # Jump (Bastion) Host Details
    bastion_user = var.username
    bastion_host = module.project_main_nodes["haProxyLbMaster"].public_ip_address
  }

  provisioner "remote-exec" {
    inline = [
      "set -ex",
      "sudo systemctl is-active --quiet crio || sudo systemctl start crio",
      "sudo kubeadm init --kubernetes-version=$(kubeadm version -o short) --upload-certs --control-plane-endpoint=${local.decoded_vault_yaml.cloudflare.zone} --apiserver-bind-port=${var.kubeServerApiServerBindPort} --certificate-key=${trimspace(data.external.certs.result.certs)} --cri-socket=${var.criSocket} --pod-network-cidr=${var.podNetworkCidr} --service-cidr=${var.serviceCidr} 2>&1 | tee /tmp/kubeadm-init.log || { cat /tmp/kubeadm-init.log; exit 1; }"
    ]
  }

  depends_on = [
    module.project_k8s_ansible_wait_for_cloud_init
  ]
}

# Extract kube config file from Prime Master Node
resource "ssh_sensitive_resource" "kube_config" {
  # Target (Private) Host Details
  host        = local.master_nodes["master01"].network_interface.ip_configuration.private_ip_address
  user        = var.username
  private_key = file("~/.ssh/id_ed25519")

  # Jump (Bastion) Host Details
  bastion_host        = module.project_main_nodes["haProxyLbMaster"].public_ip_address
  bastion_user        = var.username
  bastion_private_key = file("~/.ssh/id_ed25519.pub")

  # Fail faster while testing (default is 5m)
  timeout = "1m"

  commands = [
    "sudo cat ${var.kubeConfig}"
  ]

  depends_on = [
    terraform_data.prime_master_node
  ]
}

# Store locally kube config file
module "project_k8s_local_sensitive_file_kube_config" {
  source               = "git@github.com:thanos1983/terraform//TerraformSharedModules/modules/LocalSensitiveFile"
  file_permission      = var.file_permission
  directory_permission = var.directory_permission
  filename             = local.kubeConfigDestination
  content              = ssh_sensitive_resource.kube_config.result
}

# Create Bootstrap Token
data "external" "token" {
  program = ["bash", "${path.module}/scripts/bootstrapToken.sh"]

  query = {
    # arbitrary map from strings to strings, passed
    # to the external program as the data query.
    kubeconfig = local.kubeConfigDestination
  }

  depends_on = [
    module.project_k8s_local_sensitive_file_kube_config
  ]
}

# Instantiate Secondary Master Nodes
resource "terraform_data" "secondary_master_nodes" {
  for_each = setsubtract(keys(local.master_nodes), ["master01"])
  connection {
    # Target (Private) Host Details
    type = "ssh"
    user = var.username
    host = local.master_nodes[each.key].network_interface.ip_configuration.private_ip_address

    # Jump (Bastion) Host Details
    bastion_user = var.username
    bastion_host = module.project_main_nodes["haProxyLbMaster"].public_ip_address
  }

  provisioner "remote-exec" {
    inline = [
      "sudo ${trimspace(data.external.token.result.token)} --control-plane --certificate-key=${trimspace(data.external.certs.result.certs)} --cri-socket=${var.criSocket} --control-plane",
    ]
  }

  depends_on = [
    terraform_data.prime_master_node
  ]
}

# Instantiate Worker Nodes
resource "terraform_data" "worker_nodes" {
  for_each = local.worker_nodes
  connection {
    # Target (Private) Host Details
    type = "ssh"
    user = var.username
    host = local.worker_nodes[each.key].network_interface.ip_configuration.private_ip_address

    # Jump (Bastion) Host Details
    bastion_host = module.project_main_nodes["haProxyLbMaster"].public_ip_address
    bastion_user = var.username
  }

  provisioner "remote-exec" {
    inline = [
      "sudo ${trimspace(data.external.token.result.token)} --cri-socket=${var.criSocket}"
    ]
  }

  provisioner "local-exec" {
    command = <<-EOT
      until kubectl get node ${lower(each.value.linux_virtual_machine.name)} --kubeconfig ${local.kubeConfigDestination} >/dev/null 2>&1; do
        echo "Waiting for ${lower(each.value.linux_virtual_machine.name)} to register..."
        sleep 5
      done
      kubectl label node ${lower(each.value.linux_virtual_machine.name)} kubernetes.io/role=worker --kubeconfig ${local.kubeConfigDestination} --overwrite
    EOT
  }

  depends_on = [
    terraform_data.prime_master_node
  ]
}

# Creating Prerequisites for Azure Disk CSI driver
module "project_k8s_ansible_playbook_prerequisites_azure_disk_csi_driver" {
  source     = "git@github.com:thanos1983/terraform//Ansible/modules/Playbook"
  playbook   = var.playbook
  replayable = var.replayable
  name       = var.ansible_hostname
  tags       = ["k8sPrerequisites"]
  extra_vars = {
    faasNamespace                = var.faasNamespace
    azureDiskCsiDriverNamespace  = var.kubeNamespace
    istioNamespace               = var.istioNamespace
    secretNameTempo              = var.tempoSecretName
    ansible_hostname             = var.ansible_hostname
    openWebuiNamespace           = var.openWebuiNamespace
    ansible_connection           = var.ansible_connection
    monitoringNamespace          = var.monitoringNamespace
    certManagerNamespace         = var.certManagerNamespace
    secretNameAzureDiskCsiDriver = var.cloudConfigSecretName
    kubeConfigDestination        = local.kubeConfigDestination
    secretName                   = var.cloudflare_secretKeyRef_name
    dashboardNamespace           = var.kubernetesDashboardNamespace
    secretValue                  = module.project_cloudflare_api_token.value
    tempoSecretValue             = module.project_storage_account.primary_access_key
    azureJsonSecretValue = templatefile("${path.module}/azureDiskCsiDriver/azure.json.tftpl", {
      RESOURCE-GROUP              = module.project_resource_group.name
      SECURITYGROUPRESOURCE-GROUP = module.project_resource_group.name
      VNET-NAME                   = module.project_virtual_network.name
      LOCATION                    = module.project_resource_group.location
      SUBNET-NAME                 = module.project_virtual_network_subnet.name
      SECURITYGROUP-NAME          = module.project_network_security_group.name
      TENANT-ID                   = data.azurerm_client_config.current.tenant_id
      AADCLIENT-ID                = module.project_application_azure_disks.client_id
      SUBSCRIPTION-ID             = data.azurerm_client_config.current.subscription_id
      VNETRESOURCE-GROUP          = module.project_virtual_network.resource_group_name
      AADCLIENT-SECRET            = tolist(module.project_application_azure_disks.password).0.value
    })
  }
  depends_on = [
    terraform_data.prime_master_node,
    terraform_data.secondary_master_nodes,
    terraform_data.worker_nodes,
    module.project_k8s_local_sensitive_file_kube_config,
  ]
}

# Deploying the fundamental packages e.g. networking CNI etc.
module "project_k8s_cluster_helm_fundamental_charts_deployment" {
  source            = "git@github.com:thanos1983/terraform//Helm/modules/Release"
  for_each          = local.helm_prime_packages
  set               = each.value.set
  wait              = each.value.wait
  name              = each.value.name
  chart             = each.value.chart
  force_update      = var.force_update
  values            = each.value.values
  helm_version      = each.value.version
  namespace         = each.value.namespace
  repository        = each.value.repository
  dependency_update = var.dependency_update
  wait_for_jobs     = each.value.wait_for_jobs
  create_namespace  = each.value.create_namespace
  depends_on = [
    module.project_k8s_ansible_playbook_prerequisites_azure_disk_csi_driver
  ]
}

# Deploying Azure Disk CSI driver
module "project_k8s_cluster_helm_azure_disk_csi_deployment" {
  source            = "git@github.com:thanos1983/terraform//Helm/modules/Release"
  force_update      = var.force_update
  dependency_update = var.dependency_update
  set               = local.azure_csi_driver.set
  wait              = local.azure_csi_driver.wait
  name              = local.azure_csi_driver.name
  chart             = local.azure_csi_driver.chart
  values            = local.azure_csi_driver.values
  helm_version      = local.azure_csi_driver.version
  namespace         = local.azure_csi_driver.namespace
  repository        = local.azure_csi_driver.repository
  wait_for_jobs     = local.azure_csi_driver.wait_for_jobs
  create_namespace  = local.azure_csi_driver.create_namespace
  depends_on = [
    module.project_k8s_ansible_playbook_prerequisites_azure_disk_csi_driver,
    module.project_k8s_cluster_helm_fundamental_charts_deployment
  ]
}

# Creating Kubernetes Persistent Storage Resources
module "project_ansible_playbook_k8s_persistent_storage" {
  source     = "git@github.com:thanos1983/terraform//Ansible/modules/Playbook"
  playbook   = var.playbook
  tags       = ["k8sStorage"]
  replayable = var.replayable
  name       = var.ansible_hostname
  extra_vars = {
    ansible_hostname      = var.ansible_hostname
    ansible_connection    = var.ansible_connection
    kubeConfigDestination = local.kubeConfigDestination
    persistentStorage     = jsonencode(local.persistentStorage)
  }
  depends_on = [
    module.project_main_nodes,
    module.project_k8s_cluster_helm_azure_disk_csi_deployment
  ]
}

# Applying helm istio base deployment
module "project_k8s_cluster_helm_istio_base_deployment" {
  source            = "git@github.com:thanos1983/terraform//Helm/modules/Release"
  force_update      = var.force_update
  set               = local.istio.base.set
  dependency_update = var.dependency_update
  wait              = local.istio.base.wait
  name              = local.istio.base.name
  chart             = local.istio.base.chart
  values            = local.istio.base.values
  helm_version      = local.istio.base.version
  namespace         = local.istio.base.namespace
  repository        = local.istio.base.repository
  wait_for_jobs     = local.istio.base.wait_for_jobs
  create_namespace  = local.istio.base.create_namespace
  depends_on = [
    module.project_ansible_playbook_k8s_persistent_storage
  ]
}

# Applying helm istio discovery deployment
module "project_k8s_cluster_helm_istio_discovery_deployment" {
  source            = "git@github.com:thanos1983/terraform//Helm/modules/Release"
  force_update      = var.force_update
  dependency_update = var.dependency_update
  set               = local.istio.discovery.set
  wait              = local.istio.discovery.wait
  name              = local.istio.discovery.name
  chart             = local.istio.discovery.chart
  values            = local.istio.discovery.values
  helm_version      = local.istio.discovery.version
  namespace         = local.istio.discovery.namespace
  repository        = local.istio.discovery.repository
  wait_for_jobs     = local.istio.discovery.wait_for_jobs
  create_namespace  = local.istio.discovery.create_namespace
  depends_on = [
    module.project_k8s_cluster_helm_istio_base_deployment
  ]
}

# Applying helm istio cni deployment
module "project_k8s_cluster_helm_istio_cni_deployment" {
  source            = "git@github.com:thanos1983/terraform//Helm/modules/Release"
  force_update      = var.force_update
  set               = local.istio.cni.set
  dependency_update = var.dependency_update
  wait              = local.istio.cni.wait
  name              = local.istio.cni.name
  chart             = local.istio.cni.chart
  values            = local.istio.cni.values
  helm_version      = local.istio.cni.version
  namespace         = local.istio.cni.namespace
  repository        = local.istio.cni.repository
  wait_for_jobs     = local.istio.cni.wait_for_jobs
  create_namespace  = local.istio.cni.create_namespace
  depends_on = [
    module.project_k8s_cluster_helm_istio_discovery_deployment
  ]
}

# Apply istio telemetry tracing
resource "terraform_data" "telemetry" {
  provisioner "local-exec" {
    command = "kubectl apply -f ${path.module}/tracing/tracing.yaml --kubeconfig ${local.kubeConfigDestination}"
  }

  depends_on = [
    module.project_k8s_cluster_helm_istio_cni_deployment
  ]
}

# Applying helm istio gateway deployment
module "project_k8s_cluster_helm_istio_gateway_deployment" {
  source            = "git@github.com:thanos1983/terraform//Helm/modules/Release"
  force_update      = var.force_update
  dependency_update = var.dependency_update
  set               = local.istio.gateway.set
  wait              = local.istio.gateway.wait
  name              = local.istio.gateway.name
  chart             = local.istio.gateway.chart
  values            = local.istio.gateway.values
  helm_version      = local.istio.gateway.version
  namespace         = local.istio.gateway.namespace
  repository        = local.istio.gateway.repository
  wait_for_jobs     = local.istio.gateway.wait_for_jobs
  create_namespace  = local.istio.gateway.create_namespace
  depends_on = [
    module.project_k8s_cluster_helm_istio_cni_deployment
  ]
}

# Create the coraza WAF
resource "terraform_data" "coraza_waf" {
  triggers_replace = [
    module.project_k8s_cluster_helm_istio_gateway_deployment.id
  ]

  provisioner "local-exec" {
    command = "kubectl apply -f ${path.module}/corazaWaf/wasmPlugin.yaml --kubeconfig ${local.kubeConfigDestination}"
  }

  depends_on = [
    module.project_k8s_cluster_helm_istio_gateway_deployment
  ]
}

# Applying all helm module(s) deployment(s)
module "project_k8s_cluster_helm_deployment" {
  source            = "git@github.com:thanos1983/terraform//Helm/modules/Release"
  for_each          = local.helm_deployment
  set               = each.value.set
  wait              = each.value.wait
  name              = each.value.name
  chart             = each.value.chart
  force_update      = var.force_update
  values            = each.value.values
  helm_version      = each.value.version
  namespace         = each.value.namespace
  dependency_update = var.dependency_update
  repository        = each.value.repository
  recreate_pods     = each.value.recreate_pods
  wait_for_jobs     = each.value.wait_for_jobs
  create_namespace  = each.value.create_namespace
  depends_on = [
    module.project_k8s_cluster_helm_istio_gateway_deployment
  ]
}

# Applying all helm module(s) deployment(s)
module "project_k8s_cluster_security_helm_deployment" {
  source            = "git@github.com:thanos1983/terraform//Helm/modules/Release"
  for_each          = local.helm_security
  set               = each.value.set
  wait              = each.value.wait
  name              = each.value.name
  chart             = each.value.chart
  force_update      = var.force_update
  values            = each.value.values
  helm_version      = each.value.version
  namespace         = each.value.namespace
  dependency_update = var.dependency_update
  repository        = each.value.repository
  recreate_pods     = each.value.recreate_pods
  wait_for_jobs     = each.value.wait_for_jobs
  create_namespace  = each.value.create_namespace
  depends_on = [
    module.project_k8s_cluster_helm_deployment
  ]
}

# Applying helm headlamp deployment
module "project_k8s_cluster_helm_headlamp_deployment" {
  source            = "git@github.com:thanos1983/terraform//Helm/modules/Release"
  force_update      = var.force_update
  dependency_update = var.dependency_update
  set               = local.self-hosted-ai.headlamp.set
  wait              = local.self-hosted-ai.headlamp.wait
  name              = local.self-hosted-ai.headlamp.name
  chart             = local.self-hosted-ai.headlamp.chart
  values            = local.self-hosted-ai.headlamp.values
  helm_version      = local.self-hosted-ai.headlamp.version
  namespace         = local.self-hosted-ai.headlamp.namespace
  repository        = local.self-hosted-ai.headlamp.repository
  wait_for_jobs     = local.self-hosted-ai.headlamp.wait_for_jobs
  create_namespace  = local.self-hosted-ai.headlamp.create_namespace
  depends_on = [
    module.project_k8s_cluster_security_helm_deployment
  ]
}

# Create the headlamp admin user
resource "terraform_data" "bootstrap_headlamp_admin" {
  triggers_replace = [
    module.project_k8s_cluster_helm_headlamp_deployment.id
  ]

  provisioner "local-exec" {
    command = "kubectl apply -f ${path.module}/helmHeadlampValues/headlamp-service-account.yaml --kubeconfig ${local.kubeConfigDestination}"
  }

  depends_on = [
    module.project_k8s_cluster_helm_headlamp_deployment
  ]
}

# Applying helm ollama deployment
module "project_k8s_cluster_helm_ollama_deployment" {
  source            = "git@github.com:thanos1983/terraform//Helm/modules/Release"
  force_update      = var.force_update
  dependency_update = var.dependency_update
  set               = local.self-hosted-ai.ollama.set
  wait              = local.self-hosted-ai.ollama.wait
  name              = local.self-hosted-ai.ollama.name
  chart             = local.self-hosted-ai.ollama.chart
  values            = local.self-hosted-ai.ollama.values
  helm_version      = local.self-hosted-ai.ollama.version
  namespace         = local.self-hosted-ai.ollama.namespace
  repository        = local.self-hosted-ai.ollama.repository
  wait_for_jobs     = local.self-hosted-ai.ollama.wait_for_jobs
  create_namespace  = local.self-hosted-ai.ollama.create_namespace
  depends_on = [
    module.project_k8s_cluster_security_helm_deployment
  ]
}

# Applying helm open-webui deployment
module "project_k8s_cluster_helm_open_webui_deployment" {
  source            = "git@github.com:thanos1983/terraform//Helm/modules/Release"
  force_update      = var.force_update
  dependency_update = var.dependency_update
  set               = local.self-hosted-ai.open-webui.set
  wait              = local.self-hosted-ai.open-webui.wait
  name              = local.self-hosted-ai.open-webui.name
  chart             = local.self-hosted-ai.open-webui.chart
  values            = local.self-hosted-ai.open-webui.values
  helm_version      = local.self-hosted-ai.open-webui.version
  namespace         = local.self-hosted-ai.open-webui.namespace
  repository        = local.self-hosted-ai.open-webui.repository
  wait_for_jobs     = local.self-hosted-ai.open-webui.wait_for_jobs
  create_namespace  = local.self-hosted-ai.open-webui.create_namespace
  depends_on = [
    module.project_k8s_cluster_helm_ollama_deployment
  ]
}

# Create desired CertManager Issuer(s)
module "project_k8s_ansible_playbook_cert_manager_issuer" {
  source     = "git@github.com:thanos1983/terraform//Ansible/modules/Playbook"
  playbook   = var.playbook
  tags       = ["k8sIssuer"]
  replayable = var.replayable
  name       = var.ansible_hostname
  extra_vars = {
    ansible_user          = var.username
    issuerNamespace       = var.istioNamespace
    ansible_hostname      = var.ansible_hostname
    acme_email            = var.CLOUDFLARE_EMAIL
    issuer_name_prod      = var.issuer_name_prod
    issuer_name_stage     = var.issuer_name_stage
    ansible_connection    = var.ansible_connection
    kubeConfigDestination = local.kubeConfigDestination
    secretKeyRef          = var.cloudflare_secretKeyRef_key
    secretName            = var.cloudflare_secretKeyRef_name
    domain                = local.decoded_vault_yaml.cloudflare.zone
  }
  depends_on = [
    module.project_k8s_cluster_helm_deployment
  ]
}

# Download Knative Manifests
module "project_k8s_download_knative_manifests" {
  source               = "git@github.com:thanos1983/terraform//TerraformSharedModules/modules/LocalFile"
  for_each             = local.knative
  content              = each.value.content
  file_permission      = var.file_permission
  filename             = each.value.filename
  directory_permission = var.directory_permission
}

# Deploy Knative Operator Manifests
module "project_k8s_deploy_knative_operator_manifests" {
  source     = "git@github.com:thanos1983/terraform//Ansible/modules/Playbook"
  tags       = ["knative"]
  playbook   = var.playbook
  replayable = var.replayable
  name       = var.ansible_hostname
  extra_vars = {
    domain                   = local.knativeDomain
    ansible_hostname         = var.ansible_hostname
    knativeServingName       = var.knativeServingName
    ansible_connection       = var.ansible_connection
    knativeEventingName      = var.knativeEventingName
    kubeConfigDestination    = local.kubeConfigDestination
    knativeServingNamespace  = var.knativeServingNamespace
    knativeEventingNamespace = var.knativeEventingNamespace
    knativeOperatorSrc       = local.knative.operator.filename
    knativeNetIstioSrc       = local.knative.net_istio.filename
  }
  depends_on = [
    module.project_k8s_download_knative_manifests,
    module.project_k8s_cluster_helm_deployment
  ]
}

# Create GW Routes
module "project_k8s_istio_gw_routes" {
  source     = "git@github.com:thanos1983/terraform//Ansible/modules/Playbook"
  playbook   = var.playbook
  replayable = var.replayable
  tags       = ["IstioGWRoutes"]
  for_each   = local.istioGateway
  name       = var.ansible_hostname
  extra_vars = {
    hosts                                        = each.value.hosts
    ansible_hostname                             = var.ansible_hostname
    component                                    = each.value.component
    namespace                                    = each.value.namespace
    secretName                                   = each.value.secretName
    commonName                                   = each.value.commonName
    ansible_connection                           = var.ansible_connection
    kubernetesVersion                            = var.kubernetes_version
    gatewayName                                  = each.value.gatewayName
    gatewayTlsMode                               = each.value.gatewayTlsMode
    gatewaySelector                              = each.value.gatewaySelector
    kubeConfigDestination                        = local.kubeConfigDestination
    virtualServiceName                           = each.value.virtualServiceName
    certificateNamespace                         = each.value.certificateNamespace
    virtualServiceGateways                       = each.value.virtualServiceGateways
    certificateIssuerRefName                     = each.value.certificateIssuerRefName
    virtualServiceHttpMatchUriPrefix             = each.value.virtualServiceHttpMatchUriPrefix
    virtualServiceHttpRouteDestinationHost       = each.value.virtualServiceHttpRouteDestinationHost
    virtualServiceHttpRouteDestinationPortNumber = each.value.virtualServiceHttpRouteDestinationPortNumber
  }
  depends_on = [
    module.project_k8s_cluster_helm_open_webui_deployment
  ]
}
