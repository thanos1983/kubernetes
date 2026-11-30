controller:
  type: daemonset
  podAnnotations:
    sidecar.istio.io/inject: "false"

alloy:
  clustering:
    enabled: true
    portName: "http" # Required for Istio service mesh compatibility
  configMap:
    content: |-
      // Discover all pods in the cluster
      discovery.kubernetes "pods" {
        role = "pod"
      }

      discovery.relabel "crio_nodes" {
        targets = discovery.kubernetes.nodes.targets

        // Replace the kubelet port (10250) with the CRI-O metrics port (9090)
        rule {
          source_labels = ["__address__"]
          regex         = "([^:]+)(?::\\d+)?"
          replacement   = "$1:9090"
          target_label  = "__address__"
        }
      }

      prometheus.scrape "crio" {
        targets    = discovery.relabel.crio_nodes.output
        forward_to = [prometheus.remote_write.default.receiver]
      }

      // Filter for Istio control plane (istiod) and data plane (istio-proxy)
      discovery.relabel "istio_metrics" {
        targets = discovery.kubernetes.pods.targets

        // Keep only istio-proxy or discovery (istiod) containers
        rule {
          source_labels = ["__meta_kubernetes_pod_container_name"]
          regex         = "istio-proxy|discovery"
          action        = "keep"
        }

        // Point scraper to Prometheus port (15020 for envoy, 15014 for istiod)
        rule {
          source_labels = ["__address__", "__meta_kubernetes_pod_annotation_prometheus_io_port"]
          regex         = "([^:]+)(?::\\d+)?;(\\d+)"
          replacement   = "$1:$2"
          target_label  = "__address__"
        }

        // Set the metrics path (usually /stats/prometheus for Envoy, /metrics for istiod)
        rule {
          source_labels = ["__meta_kubernetes_pod_annotation_prometheus_io_path"]
          regex         = "(.+)"
          target_label  = "__metrics_path__"
        }

        // Retain useful Kubernetes metadata labels
        rule {
          source_labels = ["__meta_kubernetes_namespace"]
          target_label  = "namespace"
        }
        rule {
          source_labels = ["__meta_kubernetes_pod_name"]
          target_label  = "pod"
        }
        rule {
          source_labels = ["__meta_kubernetes_pod_label_app"]
          target_label  = "app"
        }
      }

      // Scrape the discovered Istio targets
      prometheus.scrape "istio" {
        targets         = discovery.relabel.istio_metrics.output
        scrape_interval = "15s"
        forward_to      = [prometheus.remote_write.metrics_service.receiver]
      }

      prometheus.exporter.unix "linux_os" {}
      prometheus.exporter.self "alloy_metrics" {}

      prometheus.scrape "scraper" {
        targets    = prometheus.exporter.unix.linux_os.targets
        forward_to = [prometheus.remote_write.metrics_service.receiver]
      }

      prometheus.scrape "alloy" {
        targets    = prometheus.exporter.self.alloy_metrics.targets
        forward_to = [prometheus.remote_write.metrics_service.receiver]
      }

      // Example: Embedded cAdvisor scraping CRI-O containers on a Linux host
      prometheus.exporter.cadvisor "crio_containers" {
        store_container_labels = true
      }

      prometheus.scrape "cadvisor" {
        targets    = prometheus.exporter.cadvisor.crio_containers.targets
        forward_to = [prometheus.remote_write.metrics_service.receiver]
      }

      prometheus.remote_write "metrics_service" {
        endpoint {
          url = "${prometheusEndpointUrl}/api/v1/write"
          tls_config {
            insecure_skip_verify = false
          }
          queue_config {
            capacity             = 25000
            max_shards           = 50
            max_samples_per_send = 10000
            min_shards           = 1
            max_backoff          = "5s"
            retry_on_http_429    = true
          }
        }
      }

      // ISTIO ACCESS LOGS
      discovery.relabel "istio_logs" {
        targets = discovery.kubernetes.pods.targets

        // Target only the istio-proxy sidecar logs
        rule {
          source_labels = ["__meta_kubernetes_pod_container_name"]
          regex         = "istio-proxy"
          action        = "keep"
        }
        rule {
          source_labels = ["__meta_kubernetes_namespace"]
          target_label  = "namespace"
        }
        rule {
          source_labels = ["__meta_kubernetes_pod_name"]
          target_label  = "pod"
        }
      }

      loki.source.kubernetes "istio_proxy_logs" {
        targets    = discovery.relabel.istio_logs.output
        forward_to = [loki.write.in_cluster.receiver]
      }

      // Export logs to Loki
      loki.write "in_cluster" {
        endpoint {
          url = "${lokiEndpointUrl}/loki/api/v1/push"
        }
      }

      // Receive OTLP traces (Recommended for modern Istio Telemetry API)
      otelcol.receiver.otlp "istio_otlp" {
        grpc {
          endpoint = "0.0.0.0:4317"
        }
        http {
          endpoint = "0.0.0.0:4318"
        }
        output {
          traces = [otelcol.processor.batch.default.input]
        }
      }

      otelcol.processor.batch "default" {
        output {
          traces = [otelcol.exporter.otlp.tempo.input]
        }
      }

      // Export traces to Grafana Tempo
      otelcol.exporter.otlp "tempo" {
        client {
          endpoint = "tempo.monitoring.svc.cluster.local:4317"
          tls {
            insecure = true
          }
        }
      }

  # Extra ports to expose OTLP receivers
  extraPorts:
    - name: otlp-grpc
      port: 4317
      targetPort: 4317
      protocol: TCP
    - name: otlp-http
      port: 4318
      targetPort: 4318
      protocol: TCP