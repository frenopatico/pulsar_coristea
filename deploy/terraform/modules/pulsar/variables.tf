###############################################################################
# General
###############################################################################
variable "namespace" {
  type    = string
  default = "pulsar"
}

variable "cluster_name" {
  description = "Logical Pulsar cluster name (cluster1, cluster2, cluster3)"
  type        = string
}

variable "pulsar_image" {
  type    = string
  default = "apachepulsar/pulsar"
}

variable "pulsar_image_tag" {
  type    = string
  default = "3.2.0"
}

###############################################################################
# Network flags
###############################################################################
variable "enable_network_a" {
  type    = bool
  default = false
}

variable "enable_network_b" {
  type    = bool
  default = false
}

variable "is_dual_homed" {
  description = "True only for Cluster 1 – enables dual advertised listeners and bridge services"
  type        = bool
  default     = false
}

variable "broker_advertised_address" {
  description = "Explicit advertisedAddress for single-network clusters"
  type        = string
  default     = ""
}

###############################################################################
# ZooKeeper
###############################################################################
variable "zookeeper_replicas" {
  type    = number
  default = 3
}

variable "zookeeper_servers" {
  description = "Comma-separated local ZK connect string"
  type        = string
}

variable "configuration_store_servers" {
  description = "Global Configuration Store (Global ZK) connect string – same value for ALL clusters"
  type        = string
}

variable "deploy_global_zookeeper" {
  description = "Deploy the Global ZK (Configuration Store) on this cluster"
  type        = bool
  default     = false
}

variable "global_zookeeper_replicas" {
  type    = number
  default = 3
}

variable "zookeeper_storage_class" {
  type    = string
  default = "pulsar-zookeeper"
}

variable "zookeeper_data_size" {
  type    = string
  default = "20Gi"
}

variable "zookeeper_mem" {
  type    = string
  default = "-Xms512m -Xmx512m"
}

variable "zookeeper_cpu_request" {
  type    = string
  default = "200m"
}

variable "zookeeper_memory_request" {
  type    = string
  default = "512Mi"
}

variable "zookeeper_cpu_limit" {
  type    = string
  default = "500m"
}

variable "zookeeper_memory_limit" {
  type    = string
  default = "1Gi"
}

###############################################################################
# BookKeeper
###############################################################################
variable "bookie_replicas" {
  type    = number
  default = 3
}

variable "bookie_journal_storage_class" {
  type    = string
  default = "pulsar-bookie-journal"
}

variable "bookie_ledger_storage_class" {
  type    = string
  default = "pulsar-bookie-ledger"
}

variable "bookie_journal_size" {
  type    = string
  default = "20Gi"
}

variable "bookie_ledger_size" {
  type    = string
  default = "50Gi"
}

variable "bookie_mem" {
  type    = string
  default = "-Xms1g -Xmx1g -XX:MaxDirectMemorySize=1g"
}

variable "bookie_cpu_request" {
  type    = string
  default = "500m"
}

variable "bookie_memory_request" {
  type    = string
  default = "2Gi"
}

variable "bookie_cpu_limit" {
  type    = string
  default = "1"
}

variable "bookie_memory_limit" {
  type    = string
  default = "4Gi"
}

###############################################################################
# Broker
###############################################################################
variable "broker_replicas" {
  type    = number
  default = 3
}

variable "broker_mem" {
  type    = string
  default = "-Xms1g -Xmx1g -XX:MaxDirectMemorySize=1g"
}

variable "broker_cpu_request" {
  type    = string
  default = "500m"
}

variable "broker_memory_request" {
  type    = string
  default = "2Gi"
}

variable "broker_cpu_limit" {
  type    = string
  default = "1"
}

variable "broker_memory_limit" {
  type    = string
  default = "4Gi"
}

###############################################################################
# TLS secret names (created by TLS module)
###############################################################################
variable "broker_tls_secret_name" {
  type    = string
  default = "pulsar-broker-tls"
}

variable "bookie_tls_secret_name" {
  type    = string
  default = "pulsar-bookie-tls"
}

variable "ca_tls_secret_name" {
  type    = string
  default = "pulsar-ca-tls"
}
