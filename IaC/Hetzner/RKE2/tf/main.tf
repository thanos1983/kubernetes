module "project_ansible_vault" {
  source              = "git@github.com:oneNNIT/internal-azure//ansible/modules/Vault"
  vault_file          = local.vault_dir_file
  vault_password_file = var.vault_password_file
}

# Create Hetzner Cloud SSH Key Resource
module "project_hetzner_ssh_key" {
  source     = "git@github.com:oneNNIT/internal-azure//hetznercloud/modules/HetznerCloudSSHKey"
  labels     = var.labels
  name       = var.admin_ssh_key_name
  public_key = file(var.admin_ssh_key)
}

# Create Cloudflare Api Token for External DNS
module "project_cloudflare_api_token" {
  source   = "git@github.com:oneNNIT/internal-azure//cloudflare/modules/ApiToken"
  status   = var.status
  policies = local.cloudflare_policies
  name     = var.cloudflare_api_token_name
}

# Create Hetzner Floating IP (Public IP)
module "project_hetzner_floating_ip" {
  source        = "git@github.com:oneNNIT/internal-azure//hetznercloud/modules/HetznerCloudFloatingIP"
  labels        = var.labels
  name          = var.floating_ip.name
  type          = var.floating_ip.type
  home_location = local.hetzner_datacenter_location
}

# Create DNS record for domain(s)
module "project_knative_dns_records" {
  source   = "git@github.com:oneNNIT/internal-azure//cloudflare/modules/DnsRecord"
  for_each = local.cloudFlareTypeDnsRecord
  content  = each.value.content
  name     = each.value.name
  type     = each.value.type
  ttl      = each.value.ttl
  zone_id  = local.decoded_vault_yaml.cloudflare.zone_id
}

# Create Hetzner Cloud Placement Group
module "project_hetzner_placement_group" {
  source = "git@github.com:oneNNIT/internal-azure//hetznercloud/modules/HetznerCloudPlacementGroup"
  type   = "spread"
  labels = var.labels
  name   = var.placement_group
}

# Create Hetzner Cloud Network
module "project_hetzner_network" {
  source   = "git@github.com:oneNNIT/internal-azure//hetznercloud/modules/HetznerCloudNetwork"
  labels   = var.labels
  name     = local.network.virtual_network.name
  ip_range = local.network.virtual_network.ip_range
}

# Create Hetzner Cloud Network Subnets
module "project_hetzner_subnet" {
  source       = "git@github.com:oneNNIT/internal-azure//hetznercloud/modules/HetznerCloudNetworkSubnet"
  network_id   = module.project_hetzner_network.id
  type         = local.network.virtual_network.subnet.k8s.type
  ip_range     = local.network.virtual_network.subnet.k8s.ip_range
  network_zone = local.network.virtual_network.subnet.k8s.network_zone
}

# Create Hetzner Primary Public IP(s)
module "project_hetzner_primary_ip" {
  source        = "git@github.com:oneNNIT/internal-azure//hetznercloud/modules/HetznerCloudPrimaryIP"
  for_each      = merge(local.haPoxyLoadBalancer, local.master_nodes, local.worker_nodes)
  labels        = var.labels
  name          = each.value.public_ip.name
  type          = each.value.public_ip.type
  location      = each.value.public_ip.location
  assignee_type = each.value.public_ip.assignee_type
}

# Create Hetzner Server(s) and assign Private and Public IP(s)
module "project_hetzner_server" {
  source             = "git@github.com:oneNNIT/internal-azure//hetznercloud/modules/HetznerCloudServer"
  for_each           = merge(local.haPoxyLoadBalancer, local.master_nodes, local.worker_nodes)
  labels             = var.labels
  name               = each.value.linux_virtual_machine.name
  image              = each.value.linux_virtual_machine.image
  location           = each.value.linux_virtual_machine.location
  placement_group_id = module.project_hetzner_placement_group.id
  user_data          = each.value.linux_virtual_machine.user_data
  server_type        = each.value.linux_virtual_machine.server_type
  public_net_block = {
    ipv4_enabled = var.ipv4_enabled
    ipv6_enabled = var.ipv6_enabled
    ipv4         = module.project_hetzner_primary_ip[each.key].id
  }
  network_blocks = [
    {
      ip         = each.value.network.ip
      network_id = module.project_hetzner_network.id
    }
  ]
  ssh_keys = [module.project_hetzner_ssh_key.id]
  depends_on = [
    module.project_hetzner_subnet
  ]
}

# Floating IP (Public IP) Assignment
module "project_hetzner_floating_ip_assignment" {
  source         = "git@github.com:oneNNIT/internal-azure//hetznercloud/modules/HetznerCloudFloatingIPAssignment"
  floating_ip_id = module.project_hetzner_floating_ip.id
  server_id      = module.project_hetzner_server["haProxyLBMaster"].id
}

# Ansible roles to deploy HAProxy node(s)
module "project_k8s_ansible_playbook_load_balancer" {
  source     = "git@github.com:oneNNIT/internal-azure//ansible/modules/Playbook"
  for_each   = local.haPoxyLoadBalancer
  playbook   = var.playbook
  replayable = var.replayable
  tags       = each.value.tags
  name       = module.project_hetzner_server[each.key].ipv4_address
  extra_vars = {
    ansible_user      = var.username
    interface         = var.interface
    notify_master     = var.notify_master
    virtual_ipaddress = module.project_hetzner_floating_ip.ip_address
    state             = local.haPoxyLoadBalancer[each.key].keepalived.state
    priority          = local.haPoxyLoadBalancer[each.key].keepalived.priority
    unicast_src_ip    = module.project_hetzner_primary_ip[each.key].ip_address
    auth_pass         = local.decoded_vault_yaml.monitoring.haproxy.authentication.auth_pass
    unicast_peer_ip   = module.project_hetzner_primary_ip[local.haPoxyLoadBalancer[each.key].keepalived.unicast_peer_ip].ip_address
  }
  depends_on = [
    module.project_hetzner_floating_ip_assignment
  ]
}

# Ansible roles to deploy Master and Worker nodes
module "project_k8s_ansible_playbook" {
  source     = "git@github.com:oneNNIT/internal-azure//ansible/modules/Playbook"
  for_each   = merge(local.master_nodes, local.worker_nodes)
  playbook   = var.playbook
  replayable = var.replayable
  tags       = each.value.tags
  name       = module.project_hetzner_server[each.key].ipv4_address
  extra_vars = {
    ansible_user                    = var.username
    argoCdNamespace                 = var.argoCdNamespace
    rke2Type                        = each.value.rke2.type
    privateExternalIP               = each.value.network.ip
    lb_stats_uri_path               = var.haProxyStatsUriPath
    certManagerNamespace            = var.certManagerNamespace
    lb_stats_bind_port              = var.haProxyStatsBindPort
    kubeServerApiBindPort           = var.kubeServerApiBindPort
    rke2TlsSan                      = local.haproxyHostnamesList
    primeMasterNode                 = each.value.rke2.primeMasterNode
    secretName                      = var.cloudflare_secretKeyRef_name
    rke2SupervisorApiServerBindPort = var.rke2SupervisorApiServerBindPort
    domain                          = local.decoded_vault_yaml.cloudflare.zone
    secretValue                     = module.project_cloudflare_api_token.value
    lb_ip_address                   = module.project_hetzner_floating_ip.ip_address

    primeMasterNodeIp = module.project_hetzner_server["master01"].ipv4_address
  }
  depends_on = [
    module.project_k8s_ansible_playbook_load_balancer
  ]
}

# Applying all helm module(s) deployment(s)
module "project_k8s_cluster_helm_deployment_dependencies" {
  source            = "git@github.com:oneNNIT/internal-azure//helm/modules/Release"
  for_each          = local.helm_deployment_dependencies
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
  wait_for_jobs     = each.value.wait_for_jobs
  create_namespace  = each.value.create_namespace
  depends_on = [
    module.project_k8s_ansible_playbook
  ]
}

# Create desired CertManager Cluster Issuer(s)
module "project_k8s_ansible_playbook_cert_manager_cluster_issuer_ingress" {
  source     = "git@github.com:oneNNIT/internal-azure//ansible/modules/Playbook"
  tags       = ["k8sIngress"]
  playbook   = var.playbook
  replayable = var.replayable
  name       = module.project_hetzner_floating_ip.ip_address
  extra_vars = {
    ansible_user      = var.username
    acme_email        = var.CLOUDFLARE_EMAIL
    clusterIssuerName = var.clusterIssuerName
    secretKeyRef      = var.cloudflare_secretKeyRef_key
    secretName        = var.cloudflare_secretKeyRef_name
    domain            = local.decoded_vault_yaml.cloudflare.zone
  }
  depends_on = [
    module.project_k8s_cluster_helm_deployment_dependencies
  ]
}
