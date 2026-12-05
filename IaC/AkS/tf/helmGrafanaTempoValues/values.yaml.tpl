metricsGenerator:
  enabled: false
  replicas: 1

replicas: 1

tempo:
  retention: 24h # Adjust trace retention window as needed
  receivers:
    otlp:
      protocols:
        grpc:
          endpoint: "0.0.0.0:4317"
        http:
          endpoint: "0.0.0.0:4318"
  resources:
    requests:
      cpu: 250m
      memory: 512Mi
    limits:
      cpu: 1000m
      memory: 2Gi

storage:
  trace:
    backend: azure
    azure:
      storage_account_name: ${STORAGE_ACCOUNT_NAME}
      container_name: ${STORAGE_ACCOUNT_CONTAINER_NAME}
      storage_account_key: $${STORAGE_ACCOUNT_ACCESS_KEY}

distributor:
  config:
    log_received_spans:
      enabled: true
    log_discarded_spans:
      enabled: true
  extraArgs:
    - "-config.expand-env=true"
  extraEnv:
    - name: STORAGE_ACCOUNT_ACCESS_KEY
      valueFrom:
        secretKeyRef:
          name: ${TEMPO_TRACES_STG_KEY}
          key: ${TEMPO_TRACES_KEY}

compactor:
  extraArgs:
    - "-config.expand-env=true"
  extraEnv:
    - name: STORAGE_ACCOUNT_ACCESS_KEY
      valueFrom:
        secretKeyRef:
          name: ${TEMPO_TRACES_STG_KEY}
          key: ${TEMPO_TRACES_KEY}

ingester:
  extraArgs:
    - "-config.expand-env=true"
  extraEnv:
    - name: STORAGE_ACCOUNT_ACCESS_KEY
      valueFrom:
        secretKeyRef:
          name: ${TEMPO_TRACES_STG_KEY}
          key: ${TEMPO_TRACES_KEY}

querier:
  extraArgs:
    - "-config.expand-env=true"
  extraEnv:
    - name: STORAGE_ACCOUNT_ACCESS_KEY
      valueFrom:
        secretKeyRef:
          name: ${TEMPO_TRACES_STG_KEY}
          key: ${TEMPO_TRACES_KEY}

queryFrontend:
  extraArgs:
    - "-config.expand-env=true"
  extraEnv:
    - name: STORAGE_ACCOUNT_ACCESS_KEY
      valueFrom:
        secretKeyRef:
          name: ${TEMPO_TRACES_STG_KEY}
          key: ${TEMPO_TRACES_KEY}

generator:
  extraArgs:
    - "-config.expand-env=true"
  extraEnv:
    - name: STORAGE_ACCOUNT_ACCESS_KEY
      valueFrom:
        secretKeyRef:
          name: ${TEMPO_TRACES_STG_KEY}
          key: ${TEMPO_TRACES_KEY}

traces:
  otlp:
    http:
      enabled: true
    grpc:
      enabled: true
