kind = "DaemonSet"

labels = {
  containerApps = "true"
  createdWith   = "Terraform"
  environment   = "prod"
  team          = "containers"
}

floating_ip = {
  name = "ha_proxy_floating_ip"
  type = "ipv4"
}
