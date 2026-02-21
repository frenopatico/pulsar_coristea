variable "kubeconfig_path" {
  type    = string
  default = "~/.kube/config"
}

variable "kubeconfig_context" {
  type    = string
  default = "cluster3"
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
