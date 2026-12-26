from diagrams.saas.cdn import Cloudflare
from diagrams import Diagram, Cluster, Edge
from diagrams.onprem.network import Haproxy
from diagrams.k8s.infra import Master, Node
from diagrams.azure.network import PublicIpAddresses
from diagrams.azure.storage import BlobStorage, StorageAccounts
from diagrams.onprem.certificates import CertManager, LetsEncrypt
from diagrams.k8s.storage import StorageClass, PersistentVolume, PersistentVolumeClaim

with (((Diagram("High Level Design - Azure custom K8s Infrastructure",
                show=False,
                # direction="BT",
                filename="hldLocalEtcdInfra",
                graph_attr={"bgcolor": "transparent"})))):
    with Cluster("Azure Resources"):
        dnsPrime = Cloudflare("DNS Prime IP")
        dnsSecondary = Cloudflare("DNS Secondary IP")

        lbPrime = Haproxy("HAProxy LB Prime")
        lbSecondary = Haproxy("HAProxy LB Secondary")

        with Cluster("Master Node(s) Cluster"):
            masterNodePrime = Master("Control Plane Prim. Rep.")
            masterNodeSecondary = Master("Control Plane Sec. Rep.")
            masterNodeTertiary = Master("Control Plane Ter. Rep.")

            masterNodePrime >> Edge(color="black", style="dashed") << masterNodeSecondary
            masterNodeSecondary >> Edge(color="black", style="dashed") << masterNodeTertiary

        with Cluster("Worker Node(s)"):
            workerNodes = [Node("Worker Nth"),
                           Node("Worker 3rd"),
                           Node("Worker 2nd"),
                           Node("Worker 1st")]

        with Cluster("Azure Storage"):
            blobStorage = BlobStorage("BlobStorage")
            storageAccount = StorageAccounts("StorageAccount")

        with Cluster("Persistent Storage"):
            storageClass = StorageClass("StorageClass")
            persistentVolume = PersistentVolume("PersistentVolume")
            persistentVolumeClaim = PersistentVolumeClaim("PersistentVolumeClaim")

        storageClass >> Edge(color="darkblue", style="dashed") >> persistentVolume
        persistentVolume >> Edge(color="darkblue", style="dashed") >> persistentVolumeClaim
        persistentVolumeClaim >> Edge(color="darkblue", style="dashed") << workerNodes

        dnsPrime >> Edge(color="darkblue", style="dashed") << lbPrime
        workerNodes >> Edge(color="darkblue", style="dashed") << lbPrime

        dnsSecondary >> Edge(color="darkblue", style="dashed") << lbSecondary
        workerNodes >> Edge(color="darkblue", style="dashed") << lbSecondary

        lbPrime >> Edge(color="darkblue", style="dashed") << masterNodeSecondary
        lbSecondary >> Edge(color="darkblue", style="dashed") << masterNodeSecondary

        lbPrime >> Edge(color="darkblue", style="dashed") << masterNodePrime
        lbSecondary >> Edge(color="darkblue", style="dashed") << masterNodePrime

        lbPrime >> Edge(color="darkblue", style="dashed") << masterNodeTertiary
        lbSecondary >> Edge(color="darkblue", style="dashed") << masterNodeTertiary

        workerNodes >> Edge(color="darkblue", style="dashed") << blobStorage
