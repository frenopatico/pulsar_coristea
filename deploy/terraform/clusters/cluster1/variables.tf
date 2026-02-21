variable "kubeconfig_path" {
  description = "Path to kubeconfig for Cluster 1"
  type        = string
  default     = "~/.kube/config"
}

variable "kubeconfig_context" {
  description = "Kubeconfig context name for Cluster 1"
  type        = string
  default     = "cluster1"
}

variable "namespace" {
  type    = string
  default = "pulsar"
}

variable "pulsar_image" {
  type    = string
  default = "apachepulsar/pulsar"
}

variable "pulsar_image_tag" {
  type    = string
  default = "3.2.0"
}

variable "configuration_store_servers" {
  type    = string
  default = "pulsar-global-zookeeper-0.pulsar-global-zookeeper.pulsar.svc.cluster.local:2184,pulsar-global-zookeeper-1.pulsar-global-zookeeper.pulsar.svc.cluster.local:2184,pulsar-global-zookeeper-2.pulsar-global-zookeeper.pulsar.svc.cluster.local:2184"
}

variable "storage_provisioner" {
  type    = string
  default = "kubernetes.io/no-provisioner"
}

# Network A
variable "network_a_subnet" {
  type    = string
  default = "10.100.0.0/24"
}

variable "network_a_gateway" {
  type    = string
  default = "10.100.0.1"
}

variable "network_a_vlan_id" {
  type    = number
  default = 100
}

# Network B
variable "network_b_subnet" {
  type    = string
  default = "10.200.0.0/24"
}

variable "network_b_gateway" {
  type    = string
  default = "10.200.0.1"
}

variable "network_b_vlan_id" {
  type    = number
  default = 200
}
