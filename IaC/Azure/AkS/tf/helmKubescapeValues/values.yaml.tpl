clusterName: ${clusterName}

alertCRD:
  installDefault: ${installDefault}

nodeAgent:
  config:
    maxLearningPeriod: "${maxLearningPeriod}"

capabilities:
  continuousScan: ${continuousScan}
  runtimeDetection: ${runtimeDetection}
  configurationScan: ${configurationScan}
  vulnerabilityScan: ${vulnerabilityScan}
  networkPolicyService: ${networkPolicyService}

persistence:
  storageClass: "${storageClass}"
