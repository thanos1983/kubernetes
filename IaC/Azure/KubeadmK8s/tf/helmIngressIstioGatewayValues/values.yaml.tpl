# Switch workload from Deployment to DaemonSet
kind: DaemonSet

# Disable HPA since DaemonSets scale per node
autoscaling:
  enabled: false

# Optional: Pin gateway pods to specific edge/ingress nodes
nodeSelector:
  node-role.kubernetes.io/ingress: "true"

service:
  type: NodePort
  externalTrafficPolicy: Local
  ports:
    - name: status-port
      port: 15021
      protocol: TCP
      nodePort: 30021
      targetPort: 15021
    - name: http2
      port: 80
      protocol: TCP
      targetPort: 80
      nodePort: 30080
    - name: https
      port: 443
      protocol: TCP
      targetPort: 443
      nodePort: 30443
