ollama:
  enabled: false

ollamaUrls:
  - "http://ollama.${openWebuiNamespace}.svc.cluster.local:11434"

persistence:
  enabled: true
  storageClass: "default"
  size: 10Gi
  accessModes:
    - ReadWriteOnce
