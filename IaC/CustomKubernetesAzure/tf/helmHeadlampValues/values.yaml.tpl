replicaCount: ${replicaCount}

persistentVolumeClaim:
  enabled: false

pluginsManager:
  enabled: true
  baseImage: node:lts-alpine
  version: latest
  configContent: |
    plugins:
      - name: headlamp-ai
        source: https://artifacthub.io/packages/headlamp/headlamp-plugins/headlamp_ai_assistant
        version: 0.5.0-alpha
      - name: headlamp-kubescape
        source: https://artifacthub.io/packages/headlamp/kubescape-headlamp-plugin/headlamp_kubescape
        version: 0.11.2
      - name: headlamp-cert-manager
        source: https://artifacthub.io/packages/headlamp/headlamp-plugins/headlamp_cert-manager
        version: 0.1.1
      - name: headlamp-knative
        source: https://artifacthub.io/packages/headlamp/headlamp-plugins/headlamp_knative
        version: 0.4.0-beta
    installOptions:
      parallel: true
      maxConcurrent: 2

config:
  watchPlugins: true
  extraArgs:
    - "-default-dark-theme=dark"
  pluginsDir: /build/plugins
