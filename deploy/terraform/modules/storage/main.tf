###############################################################################
# Storage Module – StorageClasses & PVCs for Pulsar Bookies and ZooKeeper
###############################################################################

terraform {
  required_providers {
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = ">= 2.20"
    }
  }
}

# ── StorageClass for Bookie journal (fast SSD) ───────────────────────────────
resource "kubernetes_storage_class" "bookie_journal" {
  metadata {
    name = "pulsar-bookie-journal"
    labels = {
      "app.kubernetes.io/part-of"   = "pulsar"
      "app.kubernetes.io/component" = "bookie"
    }
  }
  storage_provisioner    = var.storage_provisioner
  reclaim_policy         = "Retain"
  volume_binding_mode    = "WaitForFirstConsumer"
  allow_volume_expansion = true

  parameters = merge(var.storage_class_parameters, {
    type = var.bookie_journal_disk_type
  })
}

# ── StorageClass for Bookie ledger ───────────────────────────────────────────
resource "kubernetes_storage_class" "bookie_ledger" {
  metadata {
    name = "pulsar-bookie-ledger"
    labels = {
      "app.kubernetes.io/part-of"   = "pulsar"
      "app.kubernetes.io/component" = "bookie"
    }
  }
  storage_provisioner    = var.storage_provisioner
  reclaim_policy         = "Retain"
  volume_binding_mode    = "WaitForFirstConsumer"
  allow_volume_expansion = true

  parameters = merge(var.storage_class_parameters, {
    type = var.bookie_ledger_disk_type
  })
}

# ── StorageClass for ZooKeeper ───────────────────────────────────────────────
resource "kubernetes_storage_class" "zookeeper" {
  metadata {
    name = "pulsar-zookeeper"
    labels = {
      "app.kubernetes.io/part-of"   = "pulsar"
      "app.kubernetes.io/component" = "zookeeper"
    }
  }
  storage_provisioner    = var.storage_provisioner
  reclaim_policy         = "Retain"
  volume_binding_mode    = "WaitForFirstConsumer"
  allow_volume_expansion = true

  parameters = var.storage_class_parameters
}

# ── Bookie Journal PVCs (one per replica) ────────────────────────────────────
resource "kubernetes_persistent_volume_claim" "bookie_journal" {
  count = var.bookie_replicas

  metadata {
    name      = "bookie-journal-${var.cluster_name}-${count.index}"
    namespace = var.namespace
    labels = {
      "app.kubernetes.io/part-of"   = "pulsar"
      "app.kubernetes.io/component" = "bookie"
      "app.kubernetes.io/instance"  = var.cluster_name
    }
  }
  spec {
    access_modes       = ["ReadWriteOnce"]
    storage_class_name = kubernetes_storage_class.bookie_journal.metadata[0].name
    resources {
      requests = {
        storage = var.bookie_journal_size
      }
    }
  }
}

# ── Bookie Ledger PVCs (one per replica) ─────────────────────────────────────
resource "kubernetes_persistent_volume_claim" "bookie_ledger" {
  count = var.bookie_replicas

  metadata {
    name      = "bookie-ledger-${var.cluster_name}-${count.index}"
    namespace = var.namespace
    labels = {
      "app.kubernetes.io/part-of"   = "pulsar"
      "app.kubernetes.io/component" = "bookie"
      "app.kubernetes.io/instance"  = var.cluster_name
    }
  }
  spec {
    access_modes       = ["ReadWriteOnce"]
    storage_class_name = kubernetes_storage_class.bookie_ledger.metadata[0].name
    resources {
      requests = {
        storage = var.bookie_ledger_size
      }
    }
  }
}

# ── ZooKeeper PVCs (one per replica) ─────────────────────────────────────────
resource "kubernetes_persistent_volume_claim" "zookeeper" {
  count = var.zookeeper_replicas

  metadata {
    name      = "zk-data-${var.cluster_name}-${count.index}"
    namespace = var.namespace
    labels = {
      "app.kubernetes.io/part-of"   = "pulsar"
      "app.kubernetes.io/component" = "zookeeper"
      "app.kubernetes.io/instance"  = var.cluster_name
    }
  }
  spec {
    access_modes       = ["ReadWriteOnce"]
    storage_class_name = kubernetes_storage_class.zookeeper.metadata[0].name
    resources {
      requests = {
        storage = var.zookeeper_data_size
      }
    }
  }
}
