###############################################################################
# Network Module – Multus NetworkAttachmentDefinitions for dual-network Pulsar
###############################################################################

terraform {
  required_providers {
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = ">= 2.20"
    }
  }
}

# ── Network A NAD ────────────────────────────────────────────────────────────
resource "kubernetes_manifest" "nad_network_a" {
  count = var.enable_network_a ? 1 : 0

  manifest = {
    apiVersion = "k8s.cni.cncf.io/v1"
    kind       = "NetworkAttachmentDefinition"
    metadata = {
      name      = "pulsar-network-a"
      namespace = var.namespace
      labels = {
        "app.kubernetes.io/part-of" = "pulsar"
        "network-zone"              = "a"
      }
    }
    spec = {
      config = jsonencode({
        cniVersion = "0.3.1"
        name       = "pulsar-network-a"
        type       = var.cni_plugin
        master     = var.network_a_master_interface
        mode       = "bridge"
        ipam = {
          type   = "whereabouts"
          range  = var.network_a_subnet
          gateway = var.network_a_gateway
        }
        vlan = var.network_a_vlan_id
      })
    }
  }
}

# ── Network B NAD ────────────────────────────────────────────────────────────
resource "kubernetes_manifest" "nad_network_b" {
  count = var.enable_network_b ? 1 : 0

  manifest = {
    apiVersion = "k8s.cni.cncf.io/v1"
    kind       = "NetworkAttachmentDefinition"
    metadata = {
      name      = "pulsar-network-b"
      namespace = var.namespace
      labels = {
        "app.kubernetes.io/part-of" = "pulsar"
        "network-zone"              = "b"
      }
    }
    spec = {
      config = jsonencode({
        cniVersion = "0.3.1"
        name       = "pulsar-network-b"
        type       = var.cni_plugin
        master     = var.network_b_master_interface
        mode       = "bridge"
        ipam = {
          type   = "whereabouts"
          range  = var.network_b_subnet
          gateway = var.network_b_gateway
        }
        vlan = var.network_b_vlan_id
      })
    }
  }
}
