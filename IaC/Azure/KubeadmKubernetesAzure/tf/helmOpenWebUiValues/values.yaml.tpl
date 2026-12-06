ollama:
  enabled: false

ollamaUrls:
  - "${ollamaUrls}"

persistence:
  enabled: true
  storageClass: "${openWebUistorageClass}"
  size: "${size}"
  accessModes:
    - ReadWriteOnce

pipelines:
  enabled: true
  persistence:
    enabled: true
    storageClass: "${openWebUiPipelinesstorageClass}"
    size: "${pipelineSize}"
    accessModes:
      - ReadWriteOnce
