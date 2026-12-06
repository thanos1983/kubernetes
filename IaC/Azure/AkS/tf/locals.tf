locals {
  # to be removed once the deployment is moved to a pipeline
  knativeDomain         = "knative.${var.zone}"
  vault_dir_file        = "${path.module}/vault/vault.yml"
  kubeConfigDestination = "${path.module}/${var.kubeConfigFilename}"
  decoded_vault_yaml    = yamldecode(module.aks_project_ansible_vault.yaml)

  cloudFlareTypeDnsRecord = {
    prime = {
      comment = "Primary record needed to trigger DNS resolution and subsequent."
      type    = "A"
      ttl     = var.ttl
      name    = "www.${var.zone}"
      content = module.aks_project_public_ips["aks"].ip_address
    }
    knative = {
      comment = "Primary record for Knative (subdomains) needed to trigger DNS resolution and subsequent."
      type    = "A"
      ttl     = var.ttl
      name    = "*.${local.knativeDomain}"
      content = module.aks_project_public_ips["aks"].ip_address
    }
  }

  aks_active_directory_admin_group = {
    admin-group = {
      description  = var.description_aad_group
      display_name = var.display_name_aad_group
      members = [
        data.azurerm_client_config.current.object_id
      ]
      owners = [
        data.azurerm_client_config.current.object_id
      ]
    }
  }

  aks_active_directory_groups = {
    "${var.demoNamespace}-dev" = {
      description  = "This group is meant to be used by the AAD users that will be assigned as Full Access users of the AKS cluster under Demo-Dev Namespace."
      display_name = "Full Access AAD group, for Demo-DEV Namespace."
      owners = [
        data.azurerm_client_config.current.object_id
      ]
      members = [
        data.azurerm_client_config.current.object_id
      ]
      namespaceRoles = {
        metadata_block = {
          name = "${var.demoNamespace}-dev-role"
        }
        rule_blocks = [
          {
            api_groups = ["", "extensions", "apps"]
            resources  = ["*"]
            verbs      = ["*"]
          },
          {
            api_groups = ["batch"]
            resources  = ["jobs", "cronjobs"]
            verbs      = ["*"]
          }
        ]
      }
    }
    "${var.demoNamespace}-sit" = {
      description  = "This group is meant to be used by the AAD users that will be assigned as Full Access users of the AKS cluster under Demo-Sit Namespace."
      display_name = "Full Access AAD group, for Demo-SIT Namespace."
      owners = [
        data.azurerm_client_config.current.object_id
      ]
      members = [
        data.azurerm_client_config.current.object_id
      ]
      namespaceRoles = {
        metadata_block = {
          name = "${var.demoNamespace}-sit-role"
        }
        rule_blocks = [
          {
            api_groups = ["", "extensions", "apps"]
            resources  = ["*"]
            verbs      = ["*"]
          },
          {
            api_groups = ["batch"]
            resources  = ["jobs", "cronjobs"]
            verbs      = ["*"]
          }
        ]
      }
    }
    "${var.demoNamespace}-uat" = {
      description  = "This group is meant to be used by the AAD users that will be assigned as Full Access users of the AKS cluster under Demo-Uat Namespace."
      display_name = "Full Access AAD group, for Demo-UAT Namespace."
      owners = [
        data.azurerm_client_config.current.object_id
      ]
      members = [
        data.azurerm_client_config.current.object_id
      ]
      namespaceRoles = {
        metadata_block = {
          name = "${var.demoNamespace}-uat-role"
        }
        rule_blocks = [
          {
            api_groups = ["", "extensions", "apps"]
            resources  = ["*"]
            verbs      = ["*"]
          },
          {
            api_groups = ["batch"]
            resources  = ["jobs", "cronjobs"]
            verbs      = ["*"]
          }
        ]
      }
    }
    "${var.demoNamespace}-prod" = {
      description  = "This group is meant to be used by the AAD users that will be assigned as Full Access users of the AKS cluster under Demo-Prod Namespace."
      display_name = "Full Access AAD group, for Demo-PROD Namespace."
      owners = [
        data.azurerm_client_config.current.object_id
      ]
      members = [
        data.azurerm_client_config.current.object_id
      ]
      namespaceRoles = {
        metadata_block = {
          name = "${var.demoNamespace}-prod-role"
        }
        rule_blocks = [
          {
            api_groups = ["", "extensions", "apps"]
            resources  = ["*"]
            verbs      = ["*"]
          },
          {
            api_groups = ["batch"]
            resources  = ["jobs", "cronjobs"]
            verbs      = ["*"]
          }
        ]
      }
    }
  }

  network = {
    virtual_network = {
      address_space = ["192.0.0.0/8"]
      name          = "${var.environment}vnet"
      subnets = {
        aks = {
          address_prefixes = ["192.168.0.0/16"]
          name             = "aksNodesSubnet"
        }
      }
    }
  }

  public_ips = {
    aks = {
      allocation_method = "Static"
      sku               = "Standard"
      name              = "${var.aks_cluster_name}-ip"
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
    alloy = {
      wait             = true
      recreate_pods    = true
      create_namespace = false
      wait_for_jobs    = false
      name             = "alloy"
      chart            = "alloy"
      version          = "1.16.0"
      repository       = var.grafanaHelmChartUrl
      namespace        = var.monitoring_namespace
      set              = []
      values = [
        templatefile("${path.module}/helmAlloyValues/values.yaml.tpl", {
          loggingLevel          = "info"
          loggingFormat         = "logfmt"
          environment           = var.environment
          tempoEndpoint         = "http://tempo.${var.monitoring_namespace}.svc.cluster.local:3200"
          lokiEndpointUrl       = "http://loki-gateway.${var.monitoring_namespace}.svc.cluster.local:80"
          prometheusEndpointUrl = "http://prometheus-server.${var.monitoring_namespace}.svc.cluster.local:80"
        })
      ]
    },
    argo-cd = {
      wait             = true
      create_namespace = true
      wait_for_jobs    = false
      version          = "10.20.0"
      name             = "argo-cd"
      chart            = "argo-cd"
      namespace        = var.argoCdNamespace
      repository       = "https://argoproj.github.io/argo-helm"
      set = [
        {
          # Run server without TLS
          name  = "configs.params.server\\.insecure"
          value = true
        }
      ]
      values = [
        file("${path.module}/argoCD/values.yaml")
      ]
    },
    cert-manager = {
      wait             = true
      wait_for_jobs    = false
      create_namespace = false
      version          = "1.20.5"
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
      create_namespace = false
      wait_for_jobs    = false
      version          = "1.24.0"
      name             = "external-dns"
      chart            = "external-dns"
      namespace        = var.certManagerNamespace
      repository       = "https://kubernetes-sigs.github.io/external-dns"
      set              = []
      values = [
        templatefile("${path.module}/helmExternalDnsValues/cloudflare.yaml.tpl", {
          zone                         = var.zone
          cloudflare_secretKeyRef_key  = var.cloudflare_secretKeyRef_key
          cloudflare_secretKeyRef_name = var.cloudflare_secretKeyRef_name
          txtOwnerId                   = local.decoded_vault_yaml.cloudflare.zone_id
        })
      ]
    },
    grafana = {
      create_namespace = true
      wait             = false
      wait_for_jobs    = false
      version          = "10.5.15"
      name             = "grafana"
      chart            = "grafana"
      namespace        = var.monitoring_namespace
      repository       = var.grafanaCommunityHelmChartUrl
      set              = []
      values = [
        templatefile("${path.module}/helmGrafanaValues/values.yaml.tpl", {
          namespace     = var.monitoring_namespace
          adminPassword = local.decoded_vault_yaml.monitoring.grafana.adminPassword
          tempoUrl      = "http://tempo.${var.monitoring_namespace}.svc.cluster.local:3200"
          lokiUrl       = "http://loki-gateway.${var.monitoring_namespace}.svc.cluster.local:80"
          prometheusUrl = "http://prometheus-server.${var.monitoring_namespace}.svc.cluster.local:80"
        })
      ]
    },
    loki = {
      wait             = false
      create_namespace = false
      wait_for_jobs    = false
      name             = "loki"
      chart            = "loki"
      version          = "21.6.4"
      namespace        = var.monitoring_namespace
      repository       = var.grafanaCommunityHelmChartUrl
      set              = []
      values = [
        templatefile("${path.module}/helmLokiValues/values.yaml.tpl", {
          replicas                          = var.lokiNumberOfReplicas
          REQUEST_TIMEOUT                   = "10s"
          STORAGE_ACCOUNT_NAME              = module.aks_project_storage_account.name
          STORAGE_ACCOUNT_KEY               = module.aks_project_storage_account.primary_access_key
          STORAGE_ACCOUNT_CONNECTION_STRING = module.aks_project_storage_account.primary_connection_string
          STORAGE_ACCOUNT_CONTAINER_ADMIN   = module.aks_project_storage_account_container["loki_container_admin"].name
          STORAGE_ACCOUNT_CONTAINER_RULER   = module.aks_project_storage_account_container["loki_container_ruler"].name
          STORAGE_ACCOUNT_CONTAINER_CHUNKS  = module.aks_project_storage_account_container["loki_container_chunk"].name
          PROMETHEUS_ALERT_URL              = "http://prometheus-alertmanager.${var.monitoring_namespace}.svc.cluster.local:9093"
        })
      ]
    },
    istio-base = {
      wait             = true
      create_namespace = true
      wait_for_jobs    = false
      chart            = "base"
      version          = "1.32.0"
      name             = "istio-base"
      namespace        = var.istio_namespace
      repository       = var.istioHelmChartUrl
      set = [
        {
          name  = "defaultRevision"
          value = "default"
        }
      ]
      values = []
    },
    istio-cni = {
      wait             = true
      create_namespace = true
      wait_for_jobs    = false
      chart            = "cni"
      version          = "1.32.0"
      name             = "istio-cni"
      namespace        = var.istio_namespace
      repository       = var.istioHelmChartUrl
      set              = []
      values           = []
    },
    istio-discovery = {
      wait             = true
      create_namespace = true
      wait_for_jobs    = true
      chart            = "istiod"
      version          = "1.32.0"
      name             = "istio-discovery"
      namespace        = var.istio_namespace
      repository       = var.istioHelmChartUrl
      set = [
        {
          name  = "meshConfig.accessLogFile"
          value = "/dev/stdout"
        }
      ]
      values = []
    },
    prometheus = {
      wait             = true
      create_namespace = true
      wait_for_jobs    = false
      version          = "31.0.0"
      name             = "prometheus"
      chart            = "prometheus"
      namespace        = var.monitoring_namespace
      repository       = "https://prometheus-community.github.io/helm-charts"
      set              = []
      values = [
        file("${path.module}/helmPrometheusValues/values.yaml")
      ]
    },
    reflector = {
      wait             = true
      create_namespace = false
      wait_for_jobs    = false
      version          = "10.0.81"
      chart            = "reflector"
      name             = "emberstack"
      namespace        = var.kube_namespace
      repository       = "https://emberstack.github.io/helm-charts"
      set              = []
      values           = []
    },
    sealed-secrets = {
      wait             = true
      recreate_pods    = true
      create_namespace = true
      wait_for_jobs    = false
      version          = "2.22.0"
      name             = "sealed-secrets"
      chart            = "sealed-secrets"
      namespace        = var.sealed_secrets_namespace
      repository       = "https://bitnami.github.io/sealed-secrets"
      set              = []
      values           = []
    },
    tempo = {
      wait             = true
      recreate_pods    = true
      create_namespace = false
      wait_for_jobs    = false
      version          = "3.2.1"
      name             = "tempo"
      chart            = "tempo"
      namespace        = var.monitoring_namespace
      repository       = var.grafanaCommunityHelmChartUrl
      set              = []
      values = [
        templatefile("${path.module}/helmGrafanaTempoValues/values.yaml.tpl", {
          TEMPO_TRACES_KEY               = var.tempo_traces_key
          TEMPO_TRACES_STG_KEY           = var.tempo_traces_stg_key
          STORAGE_ACCOUNT_NAME           = module.aks_project_storage_account.name
          STORAGE_ACCOUNT_ACCESS_KEY     = module.aks_project_storage_account.primary_access_key
          STORAGE_ACCOUNT_CONTAINER_NAME = module.aks_project_storage_account_container["tempo_container_name"].name
        })
      ]
    }
    vulture = {
      wait             = true
      recreate_pods    = true
      create_namespace = false
      wait_for_jobs    = false
      version          = "0.16.0"
      name             = "tempo-vulture"
      chart            = "tempo-vulture"
      namespace        = var.monitoring_namespace
      repository       = var.grafanaCommunityHelmChartUrl
      set              = []
      values = [
        templatefile("${path.module}/helmGrafanaVultureValues/values.yaml.tpl", {
          tempoEndPointPush  = "http://tempo.${var.monitoring_namespace}.svc.cluster.local:4317"
          tempoEndPointQuery = "http://tempo.${var.monitoring_namespace}.svc.cluster.local:3200"
        })
      ]
    }
  }

  helm_deployment = {
    kubescape = {
      wait             = true
      recreate_pods    = true
      create_namespace = true
      wait_for_jobs    = false
      version          = "1.42.0"
      name             = "kubescape-operator"
      chart            = "kubescape-operator"
      namespace        = var.kubescapeNamespace
      repository       = "https://kubescape.github.io/helm-charts/"
      set = [
        {
          name  = "clusterName"
          value = "kubectl config current-context --kubeconfig ${local.kubeConfigDestination}"
        }
      ]
      values = [
        templatefile("${path.module}/helmKubescapeValues/values.yaml.tpl", {
          installDefault       = true
          maxLearningPeriod    = "10m"
          continuousScan       = "enable"
          runtimeDetection     = "enable"
          configurationScan    = "enable"
          vulnerabilityScan    = "enable"
          networkPolicyService = "enable"
          storageClass         = "default"
          clusterName          = "custom-azure-k8s"
        })
      ]
    },
    istio-gateway = {
      wait_for_jobs = true
      version       = "1.32.0"
      chart         = "gateway"
      namespace     = var.istio_namespace
      name          = "istio-ingressgateway"
      repository    = var.istioHelmChartUrl
      set = [
        {
          name  = "replicaCount"
          value = var.ingressReplicaCount
        },
        {
          name  = "service.loadBalancerIP"
          value = module.aks_project_public_ips["aks"].ip_address
        }
      ]
      values = [
        templatefile("${path.module}/helmIngressIstioGatewayValues/values.yaml.tpl", {
          zone = var.zone
        })
      ]
    },
    # kiali = {
    #   create_namespace = true
    #   wait_for_jobs    = false
    #   version          = "2.7.1"
    #   name             = "kiali"
    #   chart            = "kiali-operator"
    #   namespace        = var.kialiNamespace
    #   repository       = "https://kiali.org/helm-charts"
    #   set = [
    #     {
    #       name  = "cr.create"
    #       value = "true"
    #     },
    #     {
    #       name  = "cr.create"
    #       value = "true"
    #     },
    #     {
    #       name  = "cr.namespace"
    #       value = var.istio_namespace
    #     },
    #     {
    #       name  = "cr.spec.auth.strategy"
    #       value = "anonymous"
    #     },
    #     {
    #       name  = "cr.spec.external_services.grafana.in_cluster_url"
    #       value = "http://grafana.${var.monitoring_namespace}.svc.cluster.local"
    #     },
    #     {
    #       name  = "cr.spec.external_services.prometheus.url"
    #       value = "http://prometheus-server.${var.monitoring_namespace}.svc.cluster.local"
    #     }
    #   ]
    #   values = []
    # }
  }

  self-hosted-ai = {
    headlamp = {
      wait             = true
      recreate_pods    = true
      create_namespace = false
      wait_for_jobs    = false
      version          = "0.46.0"
      name             = "headlamp"
      chart            = "headlamp"
      namespace        = var.kube_namespace
      repository       = "https://kubernetes-sigs.github.io/headlamp/"
      set              = []
      values = [
        templatefile("${path.module}/helmHeadlampValues/values.yaml.tpl", {
          replicaCount = var.headlampReplicaCount
        })
      ]
    },
    ollama = {
      wait             = true
      recreate_pods    = true
      create_namespace = false
      wait_for_jobs    = false
      chart            = "ollama"
      name             = "ollama"
      version          = "1.96.0"
      namespace        = var.openWebuiNamespace
      repository       = "https://helm.otwld.com/"
      set              = []
      values = [
        templatefile("${path.module}/helmOllamaValues/values.yaml.tpl", {
          size             = "10Gi"
          storageClass     = "default"
          numberOfReplicas = var.ollamaNumberOfReplicas
        })
      ]
    },
    open-webui = {
      wait             = true
      recreate_pods    = true
      create_namespace = false
      wait_for_jobs    = false
      version          = "18.5.0"
      chart            = "open-webui"
      name             = "open-webui"
      namespace        = var.openWebuiNamespace
      repository       = "https://helm.openwebui.com/"
      set              = []
      values = [
        templatefile("${path.module}/helmOpenWebUiValues/values.yaml.tpl", {
          size         = "10Gi"
          storageClass = "default"
          ollamaUrls   = "http://ollama.${var.openWebuiNamespace}.svc.cluster.local:11434"
        })
      ]
    }
  }

  istioGateway = {
    argoCdGateway = {
      yaml_body = templatefile("${path.module}/gatewayVirtualServiceCertificatesTemplates/gateway.yaml.tpl", {
        labels = {
          "app.kubernetes.io/component" = "argoCD"
          "app.kubernetes.io/name"      = "argoCdGateway"
          "app.kubernetes.io/instance"  = "argo-cd-terraform"
          "app.kubernetes.io/version"   = var.kubernetes_version
        }
        gatewayTlsMode   = "SIMPLE"
        gatewaySelector  = "ingressgateway"
        gatewayNamespace = var.argoCdNamespace
        hosts            = ["argo-cd.${var.zone}"]
        gatewayName      = "istio-ingressgateway-argo-cd"
        secretName       = "argo-cd-${var.secret_key_ref}"
      })
    },
    argoCdCertificate = {
      yaml_body = templatefile("${path.module}/gatewayVirtualServiceCertificatesTemplates/certificate.yaml.tpl", {
        labels = {
          "app.kubernetes.io/component" = "argoCD"
          "app.kubernetes.io/instance"  = "argo-cd-terraform"
          "app.kubernetes.io/name"      = "argoCdCertificate"
          "app.kubernetes.io/version"   = var.kubernetes_version
        }
        certificateIssuerRefName = var.issuer_name
        certificateNamespace     = var.istio_namespace
        commonName               = "argo-cd.${var.zone}"
        hosts                    = ["argo-cd.${var.zone}"]
        secretName               = "argo-cd-${var.secret_key_ref}"
      })
    },
    argoCdVirtualService = {
      yaml_body = templatefile("${path.module}/gatewayVirtualServiceCertificatesTemplates/virtualService.yaml.tpl", {
        labels = {
          "app.kubernetes.io/component" = "argoCD"
          "app.kubernetes.io/instance"  = "argo-cd-terraform"
          "app.kubernetes.io/version"   = var.kubernetes_version
          "app.kubernetes.io/name"      = "argoCdVirtualService"
        }
        virtualServiceName                           = "istio-virtualservice-argo-cd"
        virtualServiceNamespace                      = var.argoCdNamespace
        virtualServiceHttpMatchUriPrefix             = "/"
        virtualServiceHttpRouteDestinationHost       = "argo-cd-argocd-server.${var.argoCdNamespace}.svc.cluster.local"
        virtualServiceHttpRouteDestinationPortNumber = 443
        hosts                                        = ["argo-cd.${var.zone}"]
        virtualServiceGateways                       = ["${var.argoCdNamespace}/istio-ingressgateway-argo-cd"]
      })
    },
    grafanaGateway = {
      yaml_body = templatefile("${path.module}/gatewayVirtualServiceCertificatesTemplates/gateway.yaml.tpl", {
        labels = {
          "app.kubernetes.io/component" = "grafana"
          "app.kubernetes.io/name"      = "grafanaGateway"
          "app.kubernetes.io/instance"  = "grafana-terraform"
          "app.kubernetes.io/version"   = var.kubernetes_version
        }
        gatewayTlsMode   = "SIMPLE "
        gatewaySelector  = "ingressgateway"
        hosts            = ["grafana.${var.zone}"]
        gatewayNamespace = var.monitoring_namespace
        gatewayName      = "istio-ingressgateway-grafana"
        secretName       = "grafana-${var.secret_key_ref}"
      })
    },
    grafanaCertificate = {
      yaml_body = templatefile("${path.module}/gatewayVirtualServiceCertificatesTemplates/certificate.yaml.tpl", {
        labels = {
          "app.kubernetes.io/component" = "grafana"
          "app.kubernetes.io/instance"  = "grafana-terraform"
          "app.kubernetes.io/name"      = "grafanaCertificate"
          "app.kubernetes.io/version"   = var.kubernetes_version
        }
        secretName               = "grafana-${var.secret_key_ref}"
        certificateNamespace     = var.istio_namespace
        certificateIssuerRefName = var.issuer_name
        commonName               = "grafana.${var.zone}"
        hosts                    = ["grafana.${var.zone}"]
      })
    },
    grafanaVirtualService = {
      yaml_body = templatefile("${path.module}/gatewayVirtualServiceCertificatesTemplates/virtualService.yaml.tpl", {
        labels = {
          "app.kubernetes.io/component" = "grafana"
          "app.kubernetes.io/instance"  = "grafana-terraform"
          "app.kubernetes.io/version"   = var.kubernetes_version
          "app.kubernetes.io/name"      = "grafanaVirtualService"
        }
        virtualServiceName                           = "istio-virtualservice-grafana"
        virtualServiceNamespace                      = var.monitoring_namespace
        virtualServiceHttpMatchUriPrefix             = "/"
        virtualServiceHttpRouteDestinationHost       = "grafana.${var.monitoring_namespace}.svc.cluster.local"
        virtualServiceHttpRouteDestinationPortNumber = 80
        hosts                                        = ["grafana.${var.zone}"]
        virtualServiceGateways                       = ["${var.monitoring_namespace}/istio-ingressgateway-grafana"]
      })
    },
    # kialiGateway = {
    #   yaml_body = templatefile("${path.module}/gatewayVirtualServiceCertificatesTemplates/gateway.yaml.tpl", {
    #     labels = {
    #       "app.kubernetes.io/version"   = var.kubernetes_version
    #       "app.kubernetes.io/component" = "kiali"
    #       "app.kubernetes.io/name"      = "kialiGateway"
    #       "app.kubernetes.io/instance"  = "kiali-terraform"
    #     }
    #     gatewayName      = "istio-ingressgateway-kiali"
    #     gatewayNamespace = var.kialiNamespace
    #     gatewaySelector  = "ingressgateway"
    #     gatewayTlsMode   = "SIMPLE"
    #     secretName       = "kiali-${var.secret_key_ref}"
    #     hosts            = ["kiali.${var.zone}"]
    #   })
    # },
    # kialiCertificate = {
    #   yaml_body = templatefile("${path.module}/gatewayVirtualServiceCertificatesTemplates/certificate.yaml.tpl", {
    #     labels = {
    #       "app.kubernetes.io/version"   = var.kubernetes_version
    #       "app.kubernetes.io/component" = "kiali"
    #       "app.kubernetes.io/instance"  = "kiali-terraform"
    #       "app.kubernetes.io/name"      = "kialiCertificate"
    #     }
    #     secretName               = "kiali-${var.secret_key_ref}"
    #     certificateNamespace     = var.istio_namespace
    #     certificateIssuerRefName = var.issuer_name
    #     commonName               = "kiali.${var.zone}"
    #     hosts                    = ["kiali.${var.zone}"]
    #   })
    # },
    # kialiVirtualService = {
    #   yaml_body = templatefile("${path.module}/gatewayVirtualServiceCertificatesTemplates/virtualService.yaml.tpl", {
    #     labels = {
    #       "app.kubernetes.io/version"   = var.kubernetes_version
    #       "app.kubernetes.io/component" = "kiali"
    #       "app.kubernetes.io/instance"  = "kiali-terraform"
    #       "app.kubernetes.io/name"      = "kialiVirtualService"
    #     }
    #     virtualServiceName                           = "istio-virtualservice-argo-cd"
    #     virtualServiceNamespace                      = var.kialiNamespace
    #     virtualServiceHttpMatchUriPrefix             = "/"
    #     virtualServiceHttpRouteDestinationHost       = "kiali.${var.istio_namespace}.svc.cluster.local"
    #     virtualServiceHttpRouteDestinationPortNumber = 20001
    #     hosts                                        = ["kiali.${var.zone}"]
    #     virtualServiceGateways                       = ["${var.kialiNamespace}/istio-ingressgateway-kiali"]
    #   })
    # },
    prometheusGateway = {
      yaml_body = templatefile("${path.module}/gatewayVirtualServiceCertificatesTemplates/gateway.yaml.tpl", {
        labels = {
          "app.kubernetes.io/component" = "prometheus"
          "app.kubernetes.io/name"      = "prometheusGateway"
          "app.kubernetes.io/version"   = var.kubernetes_version
          "app.kubernetes.io/instance"  = "prometheus-terraform"
        }
        gatewayNamespace = var.monitoring_namespace
        gatewayName      = "istio-ingressgateway-prometheus"
        gatewaySelector  = "ingressgateway"
        gatewayTlsMode   = "SIMPLE "
        secretName       = "prometheus-${var.secret_key_ref}"
        hosts            = ["prometheus.${var.zone}"]
      })
    },
    prometheusCertificate = {
      yaml_body = templatefile("${path.module}/gatewayVirtualServiceCertificatesTemplates/certificate.yaml.tpl", {
        labels = {
          "app.kubernetes.io/version"   = var.kubernetes_version
          "app.kubernetes.io/component" = "prometheus"
          "app.kubernetes.io/instance"  = "prometheus-terraform"
          "app.kubernetes.io/name"      = "prometheusCertificate"
        }
        secretName               = "prometheus-${var.secret_key_ref}"
        certificateNamespace     = var.istio_namespace
        certificateIssuerRefName = var.issuer_name
        commonName               = "prometheus.${var.zone}"
        hosts                    = ["prometheus.${var.zone}"]
      })
    },
    prometheusVirtualService = {
      yaml_body = templatefile("${path.module}/gatewayVirtualServiceCertificatesTemplates/virtualService.yaml.tpl", {
        labels = {
          "app.kubernetes.io/version"   = var.kubernetes_version
          "app.kubernetes.io/component" = "prometheus"
          "app.kubernetes.io/instance"  = "prometheus-terraform"
          "app.kubernetes.io/name"      = "prometheusVirtualService"
        }
        virtualServiceName                           = "istio-virtualservice-prometheus"
        virtualServiceNamespace                      = var.monitoring_namespace
        virtualServiceHttpMatchUriPrefix             = "/"
        virtualServiceHttpRouteDestinationHost       = "prometheus-server.${var.monitoring_namespace}.svc.cluster.local"
        virtualServiceHttpRouteDestinationPortNumber = 80
        hosts                                        = ["prometheus.${var.zone}"]
        virtualServiceGateways                       = ["${var.monitoring_namespace}/istio-ingressgateway-prometheus"]
      })
    },
    alloyGateway = {
      yaml_body = templatefile("${path.module}/gatewayVirtualServiceCertificatesTemplates/gateway.yaml.tpl", {
        labels = {
          "app.kubernetes.io/component" = "alloy"
          "app.kubernetes.io/name"      = "alloyGateway"
          "app.kubernetes.io/version"   = var.kubernetes_version
          "app.kubernetes.io/instance"  = "alloy-terraform"
        }
        gatewayNamespace = var.monitoring_namespace
        gatewayName      = "istio-ingressgateway-alloy"
        gatewaySelector  = "ingressgateway"
        gatewayTlsMode   = "SIMPLE "
        secretName       = "alloy-${var.secret_key_ref}"
        hosts            = ["alloy.${var.zone}"]
      })
    },
    alloyCertificate = {
      yaml_body = templatefile("${path.module}/gatewayVirtualServiceCertificatesTemplates/certificate.yaml.tpl", {
        labels = {
          "app.kubernetes.io/version"   = var.kubernetes_version
          "app.kubernetes.io/component" = "alloy"
          "app.kubernetes.io/instance"  = "alloy-terraform"
          "app.kubernetes.io/name"      = "alloyCertificate"
        }
        secretName               = "alloy-${var.secret_key_ref}"
        certificateNamespace     = var.istio_namespace
        certificateIssuerRefName = var.issuer_name
        commonName               = "alloy.${var.zone}"
        hosts                    = ["alloy.${var.zone}"]
      })
    },
    alloyVirtualService = {
      yaml_body = templatefile("${path.module}/gatewayVirtualServiceCertificatesTemplates/virtualService.yaml.tpl", {
        labels = {
          "app.kubernetes.io/version"   = var.kubernetes_version
          "app.kubernetes.io/component" = "alloy"
          "app.kubernetes.io/instance"  = "alloy-terraform"
          "app.kubernetes.io/name"      = "alloyVirtualService"
        }
        virtualServiceName                           = "istio-virtualservice-alloy"
        virtualServiceNamespace                      = var.monitoring_namespace
        virtualServiceHttpMatchUriPrefix             = "/"
        virtualServiceHttpRouteDestinationHost       = "alloy.${var.monitoring_namespace}.svc.cluster.local"
        virtualServiceHttpRouteDestinationPortNumber = 12345
        hosts                                        = ["alloy.${var.zone}"]
        virtualServiceGateways                       = ["${var.monitoring_namespace}/istio-ingressgateway-alloy"]
      })
    },
    headlampGateway = {
      yaml_body = templatefile("${path.module}/gatewayVirtualServiceCertificatesTemplates/gateway.yaml.tpl", {
        labels = {
          "app.kubernetes.io/component" = "headlamp"
          "app.kubernetes.io/name"      = "headlampGateway"
          "app.kubernetes.io/version"   = var.kubernetes_version
          "app.kubernetes.io/instance"  = "headlamp-terraform"
        }
        gatewayNamespace = var.monitoring_namespace
        gatewayName      = "istio-ingressgateway-headlamp"
        gatewaySelector  = "ingressgateway"
        gatewayTlsMode   = "SIMPLE "
        secretName       = "headlamp-${var.secret_key_ref}"
        hosts            = ["headlamp.${var.zone}"]
      })
    },
    headlampCertificate = {
      yaml_body = templatefile("${path.module}/gatewayVirtualServiceCertificatesTemplates/certificate.yaml.tpl", {
        labels = {
          "app.kubernetes.io/version"   = var.kubernetes_version
          "app.kubernetes.io/component" = "headlamp"
          "app.kubernetes.io/instance"  = "headlamp-terraform"
          "app.kubernetes.io/name"      = "headlampCertificate"
        }
        secretName               = "headlamp-${var.secret_key_ref}"
        certificateNamespace     = var.istio_namespace
        certificateIssuerRefName = var.issuer_name
        commonName               = "headlamp.${var.zone}"
        hosts                    = ["headlamp.${var.zone}"]
      })
    },
    headlampVirtualService = {
      yaml_body = templatefile("${path.module}/gatewayVirtualServiceCertificatesTemplates/virtualService.yaml.tpl", {
        labels = {
          "app.kubernetes.io/version"   = var.kubernetes_version
          "app.kubernetes.io/component" = "headlamp"
          "app.kubernetes.io/instance"  = "headlamp-terraform"
          "app.kubernetes.io/name"      = "headlampVirtualService"
        }
        virtualServiceName                           = "istio-virtualservice-headlamp"
        virtualServiceNamespace                      = var.monitoring_namespace
        virtualServiceHttpMatchUriPrefix             = "/"
        virtualServiceHttpRouteDestinationHost       = "headlamp.${var.monitoring_namespace}.svc.cluster.local"
        virtualServiceHttpRouteDestinationPortNumber = 80
        hosts                                        = ["headlamp.${var.zone}"]
        virtualServiceGateways                       = ["${var.monitoring_namespace}/istio-ingressgateway-headlamp"]
      })
    },
    openwebuiGateway = {
      yaml_body = templatefile("${path.module}/gatewayVirtualServiceCertificatesTemplates/gateway.yaml.tpl", {
        labels = {
          "app.kubernetes.io/component" = "openwebui"
          "app.kubernetes.io/name"      = "openwebuiGateway"
          "app.kubernetes.io/version"   = var.kubernetes_version
          "app.kubernetes.io/instance"  = "openwebui-terraform"
        }
        gatewayNamespace = var.monitoring_namespace
        gatewayName      = "istio-ingressgateway-openwebui"
        gatewaySelector  = "ingressgateway"
        gatewayTlsMode   = "SIMPLE "
        secretName       = "openwebui-${var.secret_key_ref}"
        hosts            = ["openwebui.${var.zone}"]
      })
    },
    openwebuiCertificate = {
      yaml_body = templatefile("${path.module}/gatewayVirtualServiceCertificatesTemplates/certificate.yaml.tpl", {
        labels = {
          "app.kubernetes.io/version"   = var.kubernetes_version
          "app.kubernetes.io/component" = "openwebui"
          "app.kubernetes.io/instance"  = "openwebui-terraform"
          "app.kubernetes.io/name"      = "openwebuiCertificate"
        }
        secretName               = "openwebui-${var.secret_key_ref}"
        certificateNamespace     = var.istio_namespace
        certificateIssuerRefName = var.issuer_name
        commonName               = "openwebui.${var.zone}"
        hosts                    = ["openwebui.${var.zone}"]
      })
    },
    openwebuiVirtualService = {
      yaml_body = templatefile("${path.module}/gatewayVirtualServiceCertificatesTemplates/virtualService.yaml.tpl", {
        labels = {
          "app.kubernetes.io/version"   = var.kubernetes_version
          "app.kubernetes.io/component" = "openwebui"
          "app.kubernetes.io/instance"  = "openwebui-terraform"
          "app.kubernetes.io/name"      = "openwebuiVirtualService"
        }
        virtualServiceName                           = "istio-virtualservice-openwebui"
        virtualServiceNamespace                      = var.monitoring_namespace
        virtualServiceHttpMatchUriPrefix             = "/"
        virtualServiceHttpRouteDestinationHost       = "openwebui.${var.monitoring_namespace}.svc.cluster.local"
        virtualServiceHttpRouteDestinationPortNumber = 80
        hosts                                        = ["openwebui.${var.zone}"]
        virtualServiceGateways                       = ["${var.monitoring_namespace}/istio-ingressgateway-openwebui"]
      })
    }
  }

  cert_manager_issuer_manifest = {
    ιssuer_prod = {
      yaml_body = templatefile("${path.module}/certManagerManifests/issuer.yaml.tpl", {
        domain                       = var.zone
        acme_server                  = var.acme_server
        issuer_name                  = var.issuer_name
        secret_key_ref               = var.secret_key_ref
        issuer_namespace             = var.istio_namespace
        cloudflare_secretKeyRef_key  = var.cloudflare_secretKeyRef_key
        cloudflare_secretKeyRef_name = var.cloudflare_secretKeyRef_name
        acme_email                   = local.decoded_vault_yaml.cloudflare.email
      })
    }
  }

  nameSpacesToCreate = {
    (var.openWebuiNamespace) = {
      metadata = {
        name = var.openWebuiNamespace
        labels = {
          istio-injection = "disabled"
        }
      }
    },
    (var.certManagerNamespace) = {
      metadata = {
        name = var.certManagerNamespace
        labels = {
          istio-injection = "disabled"
        }
      }
    },
    (var.faasNamespace) = {
      metadata = {
        name = var.faasNamespace
        labels = {
          istio-injection = "enabled"
        }
      }
    },
    "${var.demoNamespace}-dev" = {
      metadata = {
        name = "${var.demoNamespace}-dev"
        labels = {
          istio-injection = "enabled"
        }
      }
    }
    "${var.demoNamespace}-sit" = {
      metadata = {
        name = "${var.demoNamespace}-sit"
        labels = {
          istio-injection = "enabled"
        }
      }
    }
    "${var.demoNamespace}-uat" = {
      metadata = {
        name = "${var.demoNamespace}-uat"
        labels = {
          istio-injection = "enabled"
        }
      }
    }
    "${var.demoNamespace}-prod" = {
      metadata = {
        name = "${var.demoNamespace}-prod"
        labels = {
          istio-injection = "enabled"
        }
      }
    }
    (var.monitoring_namespace) = {
      metadata = {
        name = var.monitoring_namespace
        labels = {
          istio-injection = "disabled"
        }
      }
    }
  }

  knative = {
    net_istio = {
      content  = data.http.net_istio.response_body
      filename = "${path.module}/roles/knative/files/net-istio.yaml"
    }
    operator = {
      filename = "${path.module}/roles/knative/files/operator.yaml"
      content  = replace(data.http.knative_operator.response_body, "initialDelaySeconds: 120", "initialDelaySeconds: 180")
    }
  }
}

# User permissions
data "azurerm_client_config" "current" {}
data "azurerm_subscription" "subscription" {}

data "http" "knative_operator" {
  url = "https://github.com/knative/operator/releases/download/knative-v${var.knativeOperatorVersion}/operator.yaml"
}

data "http" "net_istio" {
  url = "https://github.com/knative/net-istio/releases/download/knative-v${var.knativeNetIstioVersion}/net-istio.yaml"
}
