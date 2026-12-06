ollama:
  enabled: false

ollamaUrls:
  - "${ollamaUrls}"

persistence:
  enabled: true
  storageClass: "${openWebUistorageClass}"
  size: "${size}Gi"
  accessModes:
    - ReadWriteOnce

pipelines:
  enabled: true
  persistence:
    enabled: true
    storageClass: "${openWebUiPipelinesstorageClass}"
    size: "${pipelineSize}Gi"
    accessModes:
      - ReadWriteOnce
