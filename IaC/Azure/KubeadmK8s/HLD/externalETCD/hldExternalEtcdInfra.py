from diagrams.saas.cdn import Cloudflare
from diagrams import Diagram, Cluster, Edge
from diagrams.onprem.network import Haproxy
from diagrams.k8s.infra import Master, Node, ETCD
from diagrams.azure.network import PublicIpAddresses
from diagrams.k8s.storage import StorageClass, PersistentVolume, PersistentVolumeClaim

with (((Diagram("High Level Design - Azure custom K8s Infrastructure",
                show=False,
                # direction="TB",
                filename="hldExternalEtcdInfra",
                graph_attr={"bgcolor": "transparent"})))):
    with Cluster("Azure Resources"):
        dnsPrime = Cloudflare("DNS Prime IP")
        dnsSecondary = Cloudflare("DNS Secondary IP")

        lbPrime = Haproxy("HAProxy LB Prime")
        lbSecondary = Haproxy("HAProxy LB Secondary")

        with Cluster("Master Node(s) Cluster"):
            masterNodes = [Master("Control Plane Sec. Rep."),
                           Master("Control Plane Prim. Rep."),
                           Master("Control Plane Ter. Rep.")]

        with Cluster("ETCD Node(s) External Cluster"):
            etcdNodesPrimary = ETCD("ETCD Primary Rep.")
            etcdNodesSecondary = ETCD("ETCD Secondary Rep.")
            etcdNodesTertiary = ETCD("ETCD Tertiary Rep.")

            etcdNodesPrimary >> Edge(color="black", style="dashed") << etcdNodesSecondary
            etcdNodesSecondary >> Edge(color="black", style="dashed") << etcdNodesTertiary

        with Cluster("Worker Node(s)"):
            workerNodes = [Node("Worker Nth"),
                           Node("Worker 3rd"),
                           Node("Worker 2nd"),
                           Node("Worker 1st")]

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

    lbPrime >> Edge(color="darkblue", style="dashed") << masterNodes
    lbSecondary >> Edge(color="darkblue", style="dashed") << masterNodes
    masterNodes >> Edge(color="darkblue", style="dashed") << etcdNodesPrimary
