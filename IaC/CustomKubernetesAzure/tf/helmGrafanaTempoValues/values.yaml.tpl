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
      container_name: ${tempoContainerName}
      storage_account_name: ${storageAccountName}
      storage_account_key: ${STORAGE_ACCOUNT_ACCESS_KEY}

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
          name: ${tempoSecretKeyRefName}
          key: ${tempoSecretKeyRef}

compactor:
  extraArgs:
    - "-config.expand-env=true"
  extraEnv:
    - name: STORAGE_ACCOUNT_ACCESS_KEY
      valueFrom:
        secretKeyRef:
          name: ${tempoSecretKeyRefName}
          key: ${tempoSecretKeyRef}

ingester:
  extraArgs:
    - "-config.expand-env=true"
  extraEnv:
    - name: STORAGE_ACCOUNT_ACCESS_KEY
      valueFrom:
        secretKeyRef:
          name: ${tempoSecretKeyRefName}
          key: ${tempoSecretKeyRef}

querier:
  extraArgs:
    - "-config.expand-env=true"
  extraEnv:
    - name: STORAGE_ACCOUNT_ACCESS_KEY
      valueFrom:
        secretKeyRef:
          name: ${tempoSecretKeyRefName}
          key: ${tempoSecretKeyRef}

queryFrontend:
  extraArgs:
    - "-config.expand-env=true"
  extraEnv:
    - name: STORAGE_ACCOUNT_ACCESS_KEY
      valueFrom:
        secretKeyRef:
          name: ${tempoSecretKeyRefName}
          key: ${tempoSecretKeyRef}

generator:
  extraArgs:
    - "-config.expand-env=true"
  extraEnv:
    - name: STORAGE_ACCOUNT_ACCESS_KEY
      valueFrom:
        secretKeyRef:
            name: ${tempoSecretKeyRefName}
            key: ${tempoSecretKeyRef}

traces:
  otlp:
    http:
      enabled: true
    grpc:
      enabled: true
