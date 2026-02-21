###############################################################################
# Shared variables referenced by all cluster root modules
###############################################################################

variable "pulsar_image" {
  type    = string
  default = "apachepulsar/pulsar"
}

variable "pulsar_image_tag" {
  type    = string
  default = "3.2.0"
}

variable "namespace" {
  type    = string
  default = "pulsar"
}

# Single global configurationStoreServers string used by ALL brokers.
# Points to the Global ZK hosted on Cluster 1.
variable "configuration_store_servers" {
  description = "Global Configuration Store connect string (Global ZK on Cluster 1)"
  type        = string
  default     = "pulsar-global-zookeeper-0.pulsar-global-zookeeper.pulsar.svc.cluster.local:2184,pulsar-global-zookeeper-1.pulsar-global-zookeeper.pulsar.svc.cluster.local:2184,pulsar-global-zookeeper-2.pulsar-global-zookeeper.pulsar.svc.cluster.local:2184"
}

variable "storage_provisioner" {
  type    = string
  default = "kubernetes.io/no-provisioner"
}

variable "tls_organization" {
  type    = string
  default = "PulsarGeoReplication"
}
