policy: sync
registry: txt
txtOwnerId: ${txtOwnerId}

domainFilters:
  - ${zone}

extraArgs:
  - --cloudflare-proxied

provider:
  name: cloudflare

sources:
  - istio-gateway
  - istio-virtualservice

env:
  - name: CF_API_TOKEN
    valueFrom:
      secretKeyRef:
        key: ${cloudflare_secretKeyRef_key}
        name: ${cloudflare_secretKeyRef_name}
