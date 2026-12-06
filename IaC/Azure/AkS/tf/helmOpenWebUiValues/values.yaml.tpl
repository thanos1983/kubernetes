ollama:
  enabled: false

ollamaUrls:
  - "${ollamaUrls}"

persistence:
  enabled: true
  storageClass: "${storageClass}"
  size: "${size}"
  accessModes:
    - ReadWriteOnce
