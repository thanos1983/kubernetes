# Switch workload from Deployment to DaemonSet
kind: DaemonSet

# Disable HPA since DaemonSets scale per node
autoscaling:
  enabled: false

# Applying the PROXY protocol only to your specific ingress gateway release
podAnnotations:
  proxy.istio.io/config: '{"gatewayTopology" : { "proxyProtocol": {} }}'

service:
  type: NodePort
  externalIPs:
%{ for EXTERNAL_IP in EXTERNAL_IPS ~}
    - ${EXTERNAL_IP}
%{ endfor ~}
  externalTrafficPolicy: Local
  ports:
    - name: status-port
      port: 15021
      protocol: TCP
      targetPort: 15021
      nodePort: ${NODE_PORT_STATUS}
    - name: http2
      port: 80
      protocol: TCP
      targetPort: 8080
      nodePort: ${NODE_PORT_HTTP}
    - name: https
      port: 443
      protocol: TCP
      targetPort: 8443
      nodePort: ${NODE_PORT_HTTPS}
