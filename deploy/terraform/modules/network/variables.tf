variable "namespace" {
  description = "Kubernetes namespace for Pulsar resources"
  type        = string
  default     = "pulsar"
}

variable "cni_plugin" {
  description = "CNI plugin type for Multus (e.g. macvlan, ipvlan, bridge)"
  type        = string
  default     = "macvlan"
}

# ── Network A ────────────────────────────────────────────────────────────────
variable "enable_network_a" {
  description = "Whether to create the Network A NAD on this cluster"
  type        = bool
  default     = false
}

variable "network_a_master_interface" {
  description = "Host NIC for Network A"
  type        = string
  default     = "ens224"
}

variable "network_a_subnet" {
  description = "CIDR range for Network A IPAM"
  type        = string
  default     = "10.100.0.0/24"
}

variable "network_a_gateway" {
  description = "Gateway IP for Network A"
  type        = string
  default     = "10.100.0.1"
}

variable "network_a_vlan_id" {
  description = "VLAN tag for Network A"
  type        = number
  default     = 100
}

# ── Network B ────────────────────────────────────────────────────────────────
variable "enable_network_b" {
  description = "Whether to create the Network B NAD on this cluster"
  type        = bool
  default     = false
}

variable "network_b_master_interface" {
  description = "Host NIC for Network B"
  type        = string
  default     = "ens256"
}

variable "network_b_subnet" {
  description = "CIDR range for Network B IPAM"
  type        = string
  default     = "10.200.0.0/24"
}

variable "network_b_gateway" {
  description = "Gateway IP for Network B"
  type        = string
  default     = "10.200.0.1"
}

variable "network_b_vlan_id" {
  description = "VLAN tag for Network B"
  type        = number
  default     = 200
}
