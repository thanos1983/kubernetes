redis-ha:
  enabled: true

controller:
  replicas: 1

server:
  autoscaling:
    enabled: true
    minReplicas: 2

repoServer:
  autoscaling:
    enabled: true
    minReplicas: 2

applicationSet:
  replicas: 2

global:
  domain: ${hostname}

configs:
  params:
    server.insecure: false

server:
  ingress:
    enabled: true
    ingressClassName: ${ingressClassName}
    labels:
%{ for labels_key, labels_value in labels ~}
      ${labels_key}: ${labels_value}
%{ endfor ~}
    annotations:
%{ for annotations_key, annotations_value in annotations ~}
      ${annotations_key}: ${annotations_value}
%{ endfor ~}
    extraTls:
      - hosts:
          - ${hostname}
        secretName: ${secretName}
