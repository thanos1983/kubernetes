meshConfig:
  enableTracing: true
  extensionProviders:
    - name: alloy-tracing
      opentelemetry:
        service: ${alloyEndpoint}
        port: 4317
