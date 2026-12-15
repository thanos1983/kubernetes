# Switch workload from Deployment to DaemonSet
kind: DaemonSet

# Disable HPA since DaemonSets scale per node
autoscaling:
  enabled: false

service:
  type: NodePort
  externalTrafficPolicy: Local
  ports:
    - name: status-port
      port: 15021
      protocol: TCP
      nodePort: ${NODE_PORT_STATUS}
      targetPort: 15021
    - name: http2
      port: 80
      protocol: TCP
      targetPort: 80
      nodePort: ${NODE_PORT_HTTP}
    - name: https
      port: 443
      protocol: TCP
      targetPort: 443
      nodePort: ${NODE_PORT_HTTPS}
