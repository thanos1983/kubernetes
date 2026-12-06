locals {
  hetzner_datacenter_location = "hel1"
  vault_dir_file              = "${path.module}/vault/vault.yml"
  decoded_vault_yaml          = yamldecode(module.project_ansible_vault.yaml)

  cloudFlareTypeDnsRecord = {
    knative = {
      comment = "Primary record for prime domain (subdomains) needed to trigger DNS resolution and subsequent."
      type    = "A"
      ttl     = var.ttl
      name    = local.decoded_vault_yaml.cloudflare.zone
      content = module.project_hetzner_floating_ip.ip_address
    }
  }

  network = {
    virtual_network = {
      ip_range = "10.0.0.0/16"
      name     = "network"
      subnet = {
        k8s = {
          type         = "cloud"
          network_zone = "eu-central"
          ip_range     = "10.0.1.0/24"
        }
      }
    }
  }

  haPoxyLoadBalancer = {
    haProxyLBMaster = {
      tags = ["highAvailabilityProxy"]
      # tags = ["ping"]
      public_ip = {
        type          = "ipv4"
        assignee_type = "server"
        name          = "haProxy-ip-master"
        location      = local.hetzner_datacenter_location
      }
      keepalived = {
        priority        = 100
        state           = "MASTER"
        unicast_peer_ip = "haProxyLBSlave"
      }
      network = {
        ip = "10.0.1.5"
      }
      linux_virtual_machine = {
        server_type    = "cx23"
        admin_username = var.username
        name           = "linuxhaproxymaster"
        image          = var.ubuntu_image_version
        location       = local.hetzner_datacenter_location
        user_data = templatefile("${path.module}/templates/haproxy-cloud-init.tftpl", {
          PRIORITY                            = 100
          STATE                               = "MASTER"
          unicast_src_ip                      = "10.0.1.5"
          unicast_peer_ip                     = "10.0.1.6"
          USER                                = var.username
          INTERFACE                           = var.interface
          NOTIFY_MASTER                       = var.notify_master
          PORT_HTTP                           = var.ingressPortHttp
          PORT_HTTPS                          = var.ingressPortHttps
          TOKEN                               = var.HETZNER_API_TOKEN
          SSH_PUBLIC_KEY                      = file(var.admin_ssh_key)
          HAPROXY_STATS_URI_PATH              = var.haProxyStatsUriPath
          HAPROXY_STATS_BIND_PORT             = var.haProxyStatsBindPort
          APISERVER_BIND_PORT                 = var.kubeServerApiBindPort
          HAPROXY_STATS_WEB_PAGE_REFRESH_RATE = var.haProxyStatsRefreshRate
          RKE2SUPERVISOR_BIND_PORT            = var.rke2SupervisorApiServerBindPort
          FLOATING_IP_NAME                    = module.project_hetzner_floating_ip.name
          VIRTUAL_IP                          = module.project_hetzner_floating_ip.ip_address
          HAPROXY_USERNAME                    = local.decoded_vault_yaml.monitoring.haproxy.username
          HAPROXY_PASSWORD                    = local.decoded_vault_yaml.monitoring.haproxy.password
          auth_pass                           = local.decoded_vault_yaml.monitoring.haproxy.authentication.auth_pass
          config_master = {
            (local.master_nodes.master01.linux_virtual_machine.name) = local.master_nodes.master01.network.ip
            (local.master_nodes.master02.linux_virtual_machine.name) = local.master_nodes.master02.network.ip
            (local.master_nodes.master03.linux_virtual_machine.name) = local.master_nodes.master03.network.ip
          }
          config_worker = {
            (local.worker_nodes.worker01.linux_virtual_machine.name) = local.worker_nodes.worker01.network.ip
            (local.worker_nodes.worker02.linux_virtual_machine.name) = local.worker_nodes.worker02.network.ip
            (local.worker_nodes.worker03.linux_virtual_machine.name) = local.worker_nodes.worker03.network.ip
          }
        })
        os_disk = {
          disk_size_gb         = 32
          caching              = "ReadWrite"
          storage_account_type = "StandardSSD_LRS"
          name                 = "linuxHaProxyDisk"
        }
      }
    }
    haProxyLBSlave = {
      tags = ["highAvailabilityProxy"]
      # tags = ["ping"]
      public_ip = {
        type          = "ipv4"
        assignee_type = "server"
        name          = "haProxy-ip-slave"
        location      = local.hetzner_datacenter_location
      }
      keepalived = {
        priority        = 50
        state           = "BACKUP"
        unicast_peer_ip = "haProxyLBMaster"
      }
      network = {
        ip = "10.0.1.6"
      }
      linux_virtual_machine = {
        server_type    = "cx23"
        admin_username = var.username
        name           = "linuxhaproxyslave"
        image          = var.ubuntu_image_version
        location       = local.hetzner_datacenter_location
        user_data = templatefile("${path.module}/templates/haproxy-cloud-init.tftpl", {
          PRIORITY                            = 50
          STATE                               = "BACKUP"
          unicast_src_ip                      = "10.0.1.6"
          unicast_peer_ip                     = "10.0.1.5"
          USER                                = var.username
          INTERFACE                           = var.interface
          NOTIFY_MASTER                       = var.notify_master
          PORT_HTTP                           = var.ingressPortHttp
          PORT_HTTPS                          = var.ingressPortHttps
          TOKEN                               = var.HETZNER_API_TOKEN
          SSH_PUBLIC_KEY                      = file(var.admin_ssh_key)
          HAPROXY_STATS_URI_PATH              = var.haProxyStatsUriPath
          HAPROXY_STATS_BIND_PORT             = var.haProxyStatsBindPort
          APISERVER_BIND_PORT                 = var.kubeServerApiBindPort
          HAPROXY_STATS_WEB_PAGE_REFRESH_RATE = var.haProxyStatsRefreshRate
          RKE2SUPERVISOR_BIND_PORT            = var.rke2SupervisorApiServerBindPort
          FLOATING_IP_NAME                    = module.project_hetzner_floating_ip.name
          VIRTUAL_IP                          = module.project_hetzner_floating_ip.ip_address
          HAPROXY_USERNAME                    = local.decoded_vault_yaml.monitoring.haproxy.username
          HAPROXY_PASSWORD                    = local.decoded_vault_yaml.monitoring.haproxy.password
          auth_pass                           = local.decoded_vault_yaml.monitoring.haproxy.authentication.auth_pass
          config_master = {
            (local.master_nodes.master01.linux_virtual_machine.name) = local.master_nodes.master01.network.ip
            (local.master_nodes.master02.linux_virtual_machine.name) = local.master_nodes.master02.network.ip
            (local.master_nodes.master03.linux_virtual_machine.name) = local.master_nodes.master03.network.ip
          }
          config_worker = {
            (local.worker_nodes.worker01.linux_virtual_machine.name) = local.worker_nodes.worker01.network.ip
            (local.worker_nodes.worker02.linux_virtual_machine.name) = local.worker_nodes.worker02.network.ip
            (local.worker_nodes.worker03.linux_virtual_machine.name) = local.worker_nodes.worker03.network.ip
          }
        })
        os_disk = {
          disk_size_gb         = 32
          caching              = "ReadWrite"
          storage_account_type = "StandardSSD_LRS"
          name                 = "linuxHaProxyDisk"
        }
      }
    }
  }

  haproxyHostnamesList = join(",", [local.haPoxyLoadBalancer.haProxyLBMaster.linux_virtual_machine.name, local.haPoxyLoadBalancer.haProxyLBSlave.linux_virtual_machine.name])

  master_nodes = {
    master01 = {
      tags = ["k8sPrimeMasterNode"]
      # tags = ["ping"]
      public_ip = {
        type          = "ipv4"
        assignee_type = "server"
        name          = "master01-ip"
        location      = local.hetzner_datacenter_location
      }
      network = {
        ip = "10.0.1.7"
      }
      rke2 = {
        type            = "server"
        primeMasterNode = true
      }
      linux_virtual_machine = {
        server_type    = "cx23"
        admin_username = var.username
        name           = "linuxVmMaster01"
        image          = var.ubuntu_image_version
        location       = local.hetzner_datacenter_location
        user_data = templatefile("${path.module}/templates/k8s-cloud-init.tftpl", {
          USER           = var.username
          SSH_PUBLIC_KEY = file(var.admin_ssh_key)
        })
        os_disk = {
          disk_size_gb         = 32
          caching              = "ReadWrite"
          storage_account_type = "StandardSSD_LRS"
          name                 = "linuxVmMasterDisk01"
        }
      }
    },
    master02 = {
      tags = ["k8sSecondaryMasterNodes"]
      # tags = ["ping"]
      public_ip = {
        type          = "ipv4"
        assignee_type = "server"
        name          = "master02-ip"
        location      = local.hetzner_datacenter_location
      }
      network = {
        ip = "10.0.1.8"
      }
      rke2 = {
        type            = "server"
        primeMasterNode = false
      }
      linux_virtual_machine = {
        server_type    = "cx23"
        admin_username = var.username
        name           = "linuxVmMaster02"
        image          = var.ubuntu_image_version
        location       = local.hetzner_datacenter_location
        user_data = templatefile("${path.module}/templates/k8s-cloud-init.tftpl", {
          USER           = var.username
          SSH_PUBLIC_KEY = file(var.admin_ssh_key)
        })
        os_disk = {
          disk_size_gb         = 32
          caching              = "ReadWrite"
          storage_account_type = "StandardSSD_LRS"
          name                 = "linuxVmMasterDisk02"
        }
      }
    },
    master03 = {
      tags = ["k8sSecondaryMasterNodes"]
      # tags = ["ping"]
      public_ip = {
        type          = "ipv4"
        assignee_type = "server"
        name          = "master03-ip"
        location      = local.hetzner_datacenter_location
      }
      rke2 = {
        type            = "server"
        primeMasterNode = false
      }
      network = {
        ip = "10.0.1.9"
      }
      linux_virtual_machine = {
        server_type    = "cx23"
        admin_username = var.username
        name           = "linuxVmMaster03"
        image          = var.ubuntu_image_version
        location       = local.hetzner_datacenter_location
        user_data = templatefile("${path.module}/templates/k8s-cloud-init.tftpl", {
          USER           = var.username
          SSH_PUBLIC_KEY = file(var.admin_ssh_key)
        })
        os_disk = {
          disk_size_gb         = 32
          caching              = "ReadWrite"
          storage_account_type = "StandardSSD_LRS"
          name                 = "linuxVmMasterDisk03"
        }
      }
    }
  }

  worker_nodes = {
    worker01 = {
      tags = ["k8sWorkerNodes"]
      # tags = ["ping"]
      public_ip = {
        type          = "ipv4"
        assignee_type = "server"
        name          = "worker01-ip"
        location      = local.hetzner_datacenter_location
      }
      network = {
        ip = "10.0.1.10"
      }
      rke2 = {
        type            = "agent"
        primeMasterNode = false
      }
      linux_virtual_machine = {
        server_type    = "cx43"
        admin_username = var.username
        name           = "linuxVmWorker01"
        image          = var.ubuntu_image_version
        location       = local.hetzner_datacenter_location
        user_data = templatefile("${path.module}/templates/k8s-cloud-init.tftpl", {
          USER           = var.username
          SSH_PUBLIC_KEY = file(var.admin_ssh_key)
        })
        os_disk = {
          disk_size_gb         = 32
          caching              = "ReadWrite"
          storage_account_type = "StandardSSD_LRS"
          name                 = "linuxVmWorkerDisk01"
        }
      }
    },
    worker02 = {
      tags = ["k8sWorkerNodes"]
      # tags = ["ping"]
      public_ip = {
        type          = "ipv4"
        assignee_type = "server"
        name          = "worker02-ip"
        location      = local.hetzner_datacenter_location
      }
      network = {
        ip = "10.0.1.11"
      }
      rke2 = {
        type            = "agent"
        primeMasterNode = false
      }
      linux_virtual_machine = {
        server_type    = "cx43"
        admin_username = var.username
        name           = "linuxVmWorker02"
        image          = var.ubuntu_image_version
        location       = local.hetzner_datacenter_location
        user_data = templatefile("${path.module}/templates/k8s-cloud-init.tftpl", {
          USER           = var.username
          SSH_PUBLIC_KEY = file(var.admin_ssh_key)
        })
        os_disk = {
          disk_size_gb         = 32
          caching              = "ReadWrite"
          storage_account_type = "StandardSSD_LRS"
          name                 = "linuxVmWorkerDisk02"
        }
      }
    },
    worker03 = {
      tags = ["k8sWorkerNodes"]
      # tags = ["ping"]
      public_ip = {
        type          = "ipv4"
        assignee_type = "server"
        name          = "worker03-ip"
        location      = local.hetzner_datacenter_location
      }
      network = {
        ip = "10.0.1.12"
      }
      rke2 = {
        type            = "agent"
        primeMasterNode = false
      }
      linux_virtual_machine = {
        server_type    = "cx43"
        admin_username = var.username
        name           = "linuxVmWorker03"
        image          = var.ubuntu_image_version
        location       = local.hetzner_datacenter_location
        user_data = templatefile("${path.module}/templates/k8s-cloud-init.tftpl", {
          USER           = var.username
          SSH_PUBLIC_KEY = file(var.admin_ssh_key)
        })
        os_disk = {
          disk_size_gb         = 32
          caching              = "ReadWrite"
          storage_account_type = "StandardSSD_LRS"
          name                 = "linuxVmWorkerDisk03"
        }
      }
    }
  }

  cloudflare_policies = [
    {
      effect = "allow"
      permission_groups = [
        {
          # taken from data.cloudflare_api_token_permissions_groups_list.api_token_permissions_groups
          id = "c8fed203ed3043cba015a93ad1616f1f" # Zone Read
        },
        {
          # taken from data.cloudflare_api_token_permissions_groups_list.api_token_permissions_groups
          id = "4755a26eedb94da69e1066d98aa820be" # DNS Write
        }
      ]
      resources = jsonencode({
        "com.cloudflare.api.account.zone.${local.decoded_vault_yaml.cloudflare.zone_id}" = "*"
      })
    }
  ]

  helm_deployment_dependencies = {
    argo-cd = {
      wait             = true
      wait_for_jobs    = false
      create_namespace = false
      version          = "9.3.5"
      name             = "argo-cd"
      chart            = "argo-cd"
      namespace        = var.argoCdNamespace
      repository       = "https://argoproj.github.io/argo-helm"
      set              = []
      values = [
        templatefile("${path.module}/argoCD/values.yaml.tpl", {
          labels = {
            "app.kubernetes.io/component" = var.argoCdNamespace,
            "app.kubernetes.io/version"   = var.kubernetes_version,
            "app.kubernetes.io/instance"  = "${var.argoCdNamespace}-ansible",
            "app.kubernetes.io/name"      = "${var.argoCdNamespace}UserInterface"
          }
          annotations = {
            "nginx.ingress.kubernetes.io/ssl-passthrough"  = "true",
            "nginx.ingress.kubernetes.io/backend-protocol" = "HTTPS",
            "external-dns.alpha.kubernetes.io/hostname"    = "argocd.${local.decoded_vault_yaml.cloudflare.zone}"
            "cert-manager.io/cluster-issuer"               = var.clusterIssuerName
            "external-dns.alpha.kubernetes.io/target"      = module.project_hetzner_floating_ip.ip_address
          }
          ingressClassName = var.ingressClass
          hostname         = "argocd.${local.decoded_vault_yaml.cloudflare.zone}"
          secretName       = "${var.argoCdNamespace}-tls"
        })
      ]
    },
    cert-manager = {
      wait             = true
      wait_for_jobs    = false
      create_namespace = false
      version          = "1.19.2"
      name             = "cert-manager"
      chart            = "cert-manager"
      namespace        = var.certManagerNamespace
      repository       = "https://charts.jetstack.io"
      set = [
        {
          name  = "crds.enabled"
          value = true
        },
        {
          name  = "prometheus.enabled"
          value = true
        }
      ]
      values = []
    },
    external-dns = {
      wait             = true
      wait_for_jobs    = false
      create_namespace = false
      version          = "1.20.0"
      name             = "external-dns"
      chart            = "external-dns"
      namespace        = var.certManagerNamespace
      repository       = "https://kubernetes-sigs.github.io/external-dns"
      set              = []
      values = [
        templatefile("${path.module}/helmExternalDnsValues/cloudflare.yaml.tpl", {
          cloudflare_secretKeyRef_key  = var.cloudflare_secretKeyRef_key
          cloudflare_secretKeyRef_name = var.cloudflare_secretKeyRef_name
          txtOwnerId                   = local.decoded_vault_yaml.cloudflare.zone_id
        })
      ]
    },
    # ingress-nginx = {
    #  create_namespace = true
    #  wait             = false
    #  wait_for_jobs    = false
    #  version          = "4.14.2"
    #  name             = "ingress-nginx"
    #  namespace        = "ingress-nginx"
    #  chart            = "ingress-nginx"
    #  repository       = "https://kubernetes.github.io/ingress-nginx"
    #  set = [
    #    {
    #      name  = "controller.service.annotations.external-dns\\.alpha\\.kubernetes\\.io/ttl"
    #      value = "120"
    #    },
    #    {
    #      name  = "controller.service.annotations.service\\.beta\\.kubernetes\\.io/azure-load-balancer-health-probe-request-path"
    #      value = "/healthz"
    #    }
    #  ]
    #  values = [
    #    templatefile("${path.module}/helmIngressNginxValues/values.yaml.tpl", {
    #      kind        = var.kind
    #      httpPort    = var.ingressPortHttp
    #      httpsPort   = var.ingressPortHttps
    #      zones       = "www.${local.decoded_vault_yaml.cloudflare.zone},${local.decoded_vault_yaml.cloudflare.zone}"
    #      externalIPs = [module.project_hetzner_floating_ip.ip_address]
    #    })
    #  ]
    # }
  }
}

# User permissions
data "azurerm_client_config" "current" {}
data "azurerm_subscription" "subscription" {}
