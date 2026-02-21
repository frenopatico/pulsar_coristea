variable "namespace" {
  description = "Kubernetes namespace"
  type        = string
  default     = "pulsar"
}

variable "cluster_name" {
  description = "Logical Pulsar cluster name (cluster1, cluster2, cluster3)"
  type        = string
}

variable "storage_provisioner" {
  description = "CSI provisioner for the StorageClass (e.g. kubernetes.io/no-provisioner for local, or a CSI driver)"
  type        = string
  default     = "kubernetes.io/no-provisioner"
}

variable "storage_class_parameters" {
  description = "Extra parameters passed to the StorageClass"
  type        = map(string)
  default     = {}
}

# ── Bookie ───────────────────────────────────────────────────────────────────
variable "bookie_replicas" {
  description = "Number of Bookie instances"
  type        = number
  default     = 3
}

variable "bookie_journal_size" {
  description = "Size of each Bookie journal PVC"
  type        = string
  default     = "20Gi"
}

variable "bookie_ledger_size" {
  description = "Size of each Bookie ledger PVC"
  type        = string
  default     = "50Gi"
}

variable "bookie_journal_disk_type" {
  description = "Disk type hint for bookie journal StorageClass"
  type        = string
  default     = "ssd"
}

variable "bookie_ledger_disk_type" {
  description = "Disk type hint for bookie ledger StorageClass"
  type        = string
  default     = "ssd"
}

# ── ZooKeeper ────────────────────────────────────────────────────────────────
variable "zookeeper_replicas" {
  description = "Number of ZooKeeper instances"
  type        = number
  default     = 3
}

variable "zookeeper_data_size" {
  description = "Size of each ZooKeeper data PVC"
  type        = string
  default     = "20Gi"
}
