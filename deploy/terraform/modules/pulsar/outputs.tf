output "namespace" {
  value = kubernetes_namespace.pulsar.metadata[0].name
}

output "zookeeper_service" {
  value = kubernetes_service.zookeeper.metadata[0].name
}

output "bookie_service" {
  value = kubernetes_service.bookie.metadata[0].name
}

output "broker_service" {
  value = kubernetes_service.broker.metadata[0].name
}

output "broker_web_url" {
  value = "http://pulsar-broker.${var.namespace}.svc.cluster.local:8080"
}

output "broker_web_url_tls" {
  value = "https://pulsar-broker.${var.namespace}.svc.cluster.local:8443"
}

output "broker_service_url" {
  value = "pulsar://pulsar-broker.${var.namespace}.svc.cluster.local:6650"
}

output "broker_service_url_tls" {
  value = "pulsar+ssl://pulsar-broker.${var.namespace}.svc.cluster.local:6651"
}

output "global_zookeeper_connect" {
  description = "Connect string for the Global ZK if deployed on this cluster"
  value = var.deploy_global_zookeeper ? join(",", [
    for i in range(var.global_zookeeper_replicas) :
    "pulsar-global-zookeeper-${i}.pulsar-global-zookeeper.${var.namespace}.svc.cluster.local:2184"
  ]) : ""
}
