# vulture-values.yaml
replicas: 1

tempoAddress:
  # Monolithic Tempo single service (uses OTLP gRPC port 4317 on Tempo 3.0+)
  # Note: For Tempo 2.x with older Vulture chart versions, omit the port so it defaults to Jaeger gRPC (14250)
  push: ${tempoEndPointPush}
  # Monolithic Tempo HTTP query endpoint (default port 3200)
  query: ${tempoEndPointQuery}

serviceMonitor:
  enabled: false

podMonitor:
  enabled: false
  interval: 30s

resources:
  requests:
    cpu: 100m
    memory: 128Mi
  limits:
    cpu: 500m
    memory: 256Mi
